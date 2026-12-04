--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")
local Shop = Modules.Shop
local B = Modules.BigNum
local F = Modules.Formulas
local Schema = Modules.ProfileSchema
local Stats = Modules.Stats

type TestReceipt =
	{ PlayerId: number, ProductId: number, PurchaseId: string, CurrencySpent: number }

local connections: { [string]: (...unknown) -> () } = {}
local function signal(name: string)
	return {
		Connect = function(_, callback)
			connections[name] = callback
			return { Disconnect = function() end }
		end,
	}
end

local attrs: { [string]: unknown } = {}
local players = {
	PlayerRemoving = signal("playerRemoving"),
	GetPlayerByUserId = function(_, _)
		return nil
	end,
	GetPlayers = function()
		return {}
	end,
}
local player = {
	UserId = 42,
	Parent = players,
	GetAttribute = function(_, key: string)
		return attrs[key]
	end,
	SetAttribute = function(_, key: string, value: unknown)
		attrs[key] = value
	end,
}
players.GetPlayerByUserId = function(_, id)
	return if id == player.UserId then player else nil
end
local otherAttrs: { [string]: unknown } = {}
local otherPlayer = {
	GetAttribute = function(_, key: string)
		return otherAttrs[key]
	end,
	SetAttribute = function(_, key: string, value: unknown)
		otherAttrs[key] = value
	end,
}
players.GetPlayers = function()
	return { player, otherPlayer }
end
local profile = Schema.new(1000)
local now = 1000
local loaded: Types.ProfileData? = nil
local confirmed = false
local mutations = 0
local marketplace = { PromptGamePassPurchaseFinished = signal("passFinished") }
local config = (table.clone(Modules.Config) :: unknown) :: { [string]: unknown }
local catalog = table.clone(Shop)
catalog.Products = table.clone(Shop.Products)
for index, entry in Shop.Products do
	local product = table.clone(entry)
	product.id = 100 + index
	catalog.Products[index] = product
end
config.Shop = catalog

local stubs: { [string]: unknown } = {
	Players = players,
	MarketplaceService = marketplace,
	ReplicatedStorage = {
		Shared = {
			Config = config,
			Formulas = F,
			Stats = Stats,
			ProfileSchema = Schema,
			Types = Types,
			Util = { BigNum = B },
			Net = {
				setupServer = function() end,
				event = function(name: string)
					return { OnServerEvent = signal(name), FireClient = function() end }
				end,
			},
		},
	},
}
local shopService = luau.load(fs.readFile("src/server/Systems/ShopService.luau"), {
	environment = {
		game = {
			GetService = function(_, name: string)
				return stubs[name]
			end,
			BindToClose = function() end,
		},
		require = function(module: unknown)
			return module
		end,
		os = {
			time = function()
				return now
			end,
			clock = function()
				return now
			end,
		},
		task = { wait = coroutine.yield },
		Enum = {
			ProductPurchaseDecision = { NotProcessedYet = "pending", PurchaseGranted = "granted" },
		},
		script = {
			Parent = {
				DataService = {
					saveReceipt = function(_, id: string)
						assert(profile.purchases[id], "The grant and marker must precede the save")
						return confirmed
					end,
				},
				ShopPasses = {
					purchaseFinished = function() end,
					attach = function() end,
					tick = function() end,
				},
				StateService = {
					loaded = signal("loaded"),
					removing = signal("removing"),
					get = function(subject)
						return if subject == player then loaded else nil
					end,
					getStats = function()
						return Stats.compute(profile, 1000)
					end,
					mutate = function(_, update: (Types.ProfileData) -> ())
						mutations += 1
						update(assert(loaded))
					end,
					progressReset = { Fire = function() end },
				},
			},
		},
	},
})()
shopService.init()
local handle = ((marketplace :: unknown) :: { ProcessReceipt: (TestReceipt) -> string }).ProcessReceipt
local receipt = { PlayerId = 42, ProductId = 101, PurchaseId = "paid-100", CurrencySpent = 85 }
assert(handle(receipt) == "pending" and mutations == 0)
loaded = profile
assert(handle(receipt) == "pending" and mutations == 1)
assert(profile.tokens == 100 and profile.robuxSpent == 85)
assert(profile.purchases["paid-100"] == 1000)
assert(handle(receipt) == "pending" and mutations == 1, "A failed save must not repeat the grant")
confirmed = true
assert(handle(receipt) == "granted" and mutations == 1 and profile.tokens == 100)
assert(
	handle({ PlayerId = 42, ProductId = 999, PurchaseId = "unknown", CurrencySpent = 1 })
		== "pending"
)

local checkpoint = Shop.TOKEN_PLAYTIME_COUNTER
profile.playTime = Shop.TOKEN_INTERVAL * 2 + 15
connections.loaded(player)
assert(profile.tokens == 102 and profile.tokenTick == 1000)
assert(profile.counters[checkpoint] == Shop.TOKEN_INTERVAL * 2)
connections.loaded(player)
assert(profile.tokens == 102, "Reattaching cannot claim the same online seconds twice")

local unbuffed = Stats.compute(profile, 1000)
connections.TokenPurchase(player, "luckSurge")
assert(profile.tokens == 102 - Shop.Offers[1].cost)
assert(attrs[Shop.LuckSurge.untilAttribute] == 1000 + Shop.LuckSurge.duration)
assert(attrs.EventBannerText == "x2 Rune Luck surge active" and attrs.EventEndsAt == 1900)
assert(Stats.compute(profile, 1000).runeLuck == unbuffed.runeLuck * Shop.LuckSurge.multiplier)
assert(Stats.compute(profile, 1000 + Shop.LuckSurge.duration).runeLuck == unbuffed.runeLuck)
connections.PinCurrency(player, "stardust", false)
assert(profile.pinnedCurrencies.stardust == false)

Stats.setOwnedPasses(profile, {
	doubleEssence = true,
	doubleRuneLuck = true,
	fastRunes = true,
	autoCollect = true,
	runeClone = true,
	vip = true,
	extraTitleSlot = true,
})
local boosted = Stats.compute(profile, math.huge)
assert(B.eq(boosted.essenceValue, B.mulNum(unbuffed.essenceValue, 2)))
assert(
	boosted.runeLuck == unbuffed.runeLuck * 2 and boosted.runeInterval == unbuffed.runeInterval / 2
)
assert(
	boosted.runeBulk == unbuffed.runeBulk * 2
		and boosted.magnetInterval == Shop.AUTO_COLLECT_INTERVAL
)
local clones, slots, title, tag = Stats.shopPerks(profile)
assert(clones == 1 and slots == 2 and title == "VIP" and tag == "[VIP]")
assert(F.shopEssence(profile, boosted, Shop.Offers[3].essenceSeconds or 0).m > 0)

local lifetime = profile.essenceLifetime
local skip = { PlayerId = 42, ProductId = 106, PurchaseId = "skip", CurrencySpent = 99 }
assert(handle(skip) == "granted")
assert(profile.ascensions == 1 and profile.essenceLifetime == lifetime)
assert(B.gt(profile.currencies["shards"], B.zero()))
assert(handle(skip) == "granted" and profile.ascensions == 1)

local paidLuck = { PlayerId = 42, ProductId = 107, PurchaseId = "paid-luck", CurrencySpent = 49 }
assert(handle(paidLuck) == "granted")
local paidCounter = assert(Shop.LuckSurge.paidSecondsCounter)
assert(profile.counters[paidCounter] == Shop.LuckSurge.duration)
assert(handle(paidLuck) == "granted" and profile.counters[paidCounter] == Shop.LuckSurge.duration)
profile.counters[paidCounter] = nil

for _, def in Modules.Achievements.Definitions do
	local cap = Modules.Achievements.maxLevel(def)
	assert(F.achievementLevel(def, B.zero(), 0) == 0)
	local target = math.min(20, cap)
	assert(F.achievementLevel(def, F.achievementThreshold(def, target), 0) == target)
	assert(F.achievementLevel(def, F.achievementThreshold(def, cap), 0) == cap)
	assert(F.achievementLevel(def, B.zero(), target) == target, "Earned levels are permanent")
end

assert(Shop.SERVER_EVENT == nil)
local loop = coroutine.create(shopService.start)
assert(coroutine.resume(loop))
local function tick(timestamp: number)
	now = timestamp
	assert(coroutine.resume(loop))
end

catalog.SERVER_EVENT = { text = "Starfall weekend", startsAt = 1002, endsAt = 1902 }
tick(1001)
assert(otherAttrs.EventBannerText == nil)
connections.TokenPurchase(player, "essenceSurge")
assert(
	attrs.EventBannerText == "x2 Rune Luck & x2 Essence surge active" and attrs.EventEndsAt == 1900
)
tick(1002)
assert(attrs.EventBannerText == "Starfall weekend · x2 Rune Luck & x2 Essence surge active")
assert(attrs.EventEndsAt == 1900 and otherAttrs.EventEndsAt == 1902)
assert(
	otherAttrs.EventBannerText == "Starfall weekend",
	"A joining player can read the global event before their profile loads"
)
tick(1900)
assert(
	attrs.EventBannerText == "Starfall weekend · x2 Essence surge active"
		and attrs.EventEndsAt == 1901
)
tick(1901)
assert(attrs.EventBannerText == "Starfall weekend" and attrs.EventEndsAt == 1902)
tick(1902)
assert(attrs.EventBannerText == nil and attrs.EventEndsAt == nil)
assert(otherAttrs.EventBannerText == nil and otherAttrs.EventEndsAt == nil)

print(
	"Shop: receipt retries, online rewards, surges, event banners, passes, pins, and achievement curves passed"
)
