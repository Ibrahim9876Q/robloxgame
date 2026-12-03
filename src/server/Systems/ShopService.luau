--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local ProfileSchema = require(Shared.ProfileSchema)
local Shop = require(Shared.Config.Shop)
local Stats = require(Shared.Stats)
local Types = require(Shared.Types)
local DataService = require(script.Parent.DataService)
local ShopPasses = require(script.Parent.ShopPasses)
local StateService = require(script.Parent.StateService)
local ESSENCE: Types.CurrencyId = "essence"
local PAID_LUCK_COUNTER = assert(Shop.LuckSurge.paidSecondsCounter, "Missing paid Luck Surge timer")

type Receipt = { PlayerId: number, ProductId: number, PurchaseId: string, CurrencySpent: number }
type Action = "prompt" | "spend" | "pin"
type NoticeKind = "info" | "error" | "success"
local ShopService = {}
local products: { [string]: Shop.Product } = {}
local productsById: { [number]: Shop.Product } = {}
local passes: { [string]: Shop.Pass } = {}
local offers: { [string]: Shop.Offer } = {}
local currencies: { [string]: boolean } = {}
local lastUse: { [Player]: { [Action]: number } } = {}
local connections: { RBXScriptConnection } = {}
local stopped = false
local cadence: { [Action]: number } = {
	prompt = Shop.PROMPT_INTERVAL,
	spend = Shop.TOKEN_PURCHASE_INTERVAL,
	pin = Shop.PIN_INTERVAL,
}

for _, product in Shop.Products do
	products[product.key] = product
	if product.id then
		productsById[product.id] = product
	end
end
for _, pass in Shop.Passes do
	passes[pass.key] = pass
end
for _, offer in Shop.Offers do
	offers[offer.key] = offer
end
for _, currency in Config.Currencies do
	currencies[currency.id] = true
end

local function notify(player: Player, message: string, kind: NoticeKind)
	Net.event("Notify"):FireClient(player, { text = message, kind = kind })
end

local function allow(player: Player, action: Action): boolean
	if stopped or player.Parent ~= Players then
		return false
	end
	local times = lastUse[player]
	if not times then
		times = {}
		lastUse[player] = times
	end
	local now = os.clock()
	if now - (times[action] or -math.huge) < cadence[action] then
		return false
	end
	times[action] = now
	return true
end

local function mirrorBanner(player: Player, now: number, text: string?, endsAt: number?)
	local event = Shop.SERVER_EVENT
	if event and event.text ~= "" and now >= (event.startsAt or 0) and now < event.endsAt then
		text = if text then event.text .. " · " .. text else event.text
		endsAt = math.min(event.endsAt, endsAt or event.endsAt)
	end
	if player:GetAttribute("EventEndsAt") ~= endsAt then
		player:SetAttribute("EventEndsAt", endsAt)
	end
	if player:GetAttribute("EventBannerText") ~= text then
		player:SetAttribute("EventBannerText", text)
	end
end

local function mirrorSurges(player: Player, data: Types.PlayerData, now: number): boolean
	local changed = false
	local banner: string? = nil
	local nextExpiry: number? = nil
	for _, surge in Shop.Surges do
		local expiry = Stats.surgeExpiry(data, surge, now)
		local untilAt = if expiry > now then expiry else nil
		if untilAt then
			local description = `x{surge.multiplier} {surge.bannerStat}`
			banner = if banner then banner .. " & " .. description else description
			nextExpiry = math.min(nextExpiry or untilAt, untilAt)
		end
		if player:GetAttribute(surge.untilAttribute) ~= untilAt then
			player:SetAttribute(
				surge.multiplierAttribute,
				if untilAt then surge.multiplier else nil
			)
			player:SetAttribute(surge.untilAttribute, untilAt)
			changed = true
		end
	end
	mirrorBanner(player, now, if banner then banner .. " surge active" else nil, nextExpiry)
	return changed
end

local function extend(data: Types.PlayerData, surge: Shop.Surge, now: number)
	data.counters[surge.counter] = math.max(data.counters[surge.counter] or 0, now) + surge.duration
end

local function processReceipt(receipt: Receipt): Enum.ProductPurchaseDecision
	local pending = Enum.ProductPurchaseDecision.NotProcessedYet
	if stopped then
		return pending
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and StateService.get(player)
	if not player or not data then
		return pending
	end
	local id = receipt.PurchaseId
	if data.purchases[id] == nil then
		local product = productsById[receipt.ProductId]
		local stats = StateService.getStats(player)
		if
			not product
			or not stats
			or id == ""
			or not ProfileSchema.isWhole(receipt.CurrencySpent)
		then
			return pending
		end
		local tokens = product.tokens
		local now = os.time()
		local ascended = product.key == "skipAscension"
		local luckSurge = product.key == "luckSurge"
		if not tokens and not ascended and not luckSurge then
			return pending
		end
		local shards: Types.BigNum? = nil
		StateService.mutate(player, function(profile)
			if tokens then
				profile.tokens += tokens
			elseif ascended then
				shards = Formulas.applyShopAscension(profile, stats)
			elseif luckSurge then
				profile.counters[PAID_LUCK_COUNTER] = (profile.counters[PAID_LUCK_COUNTER] or 0)
					+ Shop.LuckSurge.duration
			end
			profile.purchases[id] = now
			profile.robuxSpent += receipt.CurrencySpent
		end)
		if data.purchases[id] == nil then
			return pending
		end
		if shards then
			StateService.progressReset:Fire(player, "ascend")
			Net.event("Ascended"):FireClient(player, {
				ascensions = data.ascensions,
				tier = Formulas.essenceTier(data.ascensions),
				shards = shards,
			})
		end
		mirrorSurges(player, data, now)
	end
	if DataService.saveReceipt(player, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return pending
end

local function prompt(player: Player, key: unknown, ...: unknown)
	if not allow(player, "prompt") or type(key) ~= "string" or select("#", ...) ~= 0 then
		return
	end
	local product, pass = products[key], passes[key]
	if (not product and not pass) or not StateService.get(player) then
		return
	end
	local id = if product then product.id else pass.id
	if not id then
		notify(player, "Coming soon", "info")
		return
	end
	if pass and ShopPasses.owns(player, pass.key) then
		notify(player, "You already own this pass.", "info")
		return
	end
	local ok = pcall(function()
		if product then
			MarketplaceService:PromptProductPurchase(player, id)
		else
			MarketplaceService:PromptGamePassPurchase(player, id)
		end
	end)
	if not ok and player.Parent == Players then
		notify(player, "Could not open the purchase prompt. Try again.", "error")
	end
end

local function spend(player: Player, key: unknown, ...: unknown)
	if not allow(player, "spend") or type(key) ~= "string" or select("#", ...) ~= 0 then
		return
	end
	local offer, data = offers[key], StateService.get(player)
	if not offer or not data then
		return
	end
	if data.tokens < offer.cost then
		notify(player, "You need more Star Tokens.", "error")
		return
	end
	local now = os.time()
	local seconds = offer.essenceSeconds
	local essence = if seconds
		then Formulas.shopEssence(data, Stats.compute(data, now), seconds)
		else nil
	StateService.mutate(player, function(profile)
		profile.tokens -= offer.cost
		local surge = offer.surge
		if surge then
			extend(profile, surge, now)
		elseif essence then
			profile.currencies[ESSENCE] = BigNum.add(profile.currencies[ESSENCE], essence)
			profile.essenceThisAscension = BigNum.add(profile.essenceThisAscension, essence)
			profile.essenceLifetime = BigNum.add(profile.essenceLifetime, essence)
		end
	end)
	mirrorSurges(player, data, now)
	notify(
		player,
		if essence then "+" .. BigNum.format(essence) .. " Essence" else offer.name .. " activated.",
		"success"
	)
end

local function pinCurrency(player: Player, id: unknown, pinned: unknown, ...: unknown)
	if
		not allow(player, "pin")
		or type(id) ~= "string"
		or type(pinned) ~= "boolean"
		or select("#", ...) ~= 0
		or not currencies[id]
	then
		return
	end
	local data = StateService.get(player)
	if data and data.pinnedCurrencies[id] ~= pinned then
		StateService.mutate(player, function(profile)
			profile.pinnedCurrencies[id] = pinned
		end)
	end
end

local function tickTokensAndSurges(player: Player, data: Types.PlayerData, now: number)
	local key = Shop.TOKEN_PLAYTIME_COUNTER
	local paidThrough = data.counters[key] or data.playTime
	local earned = math.floor((data.playTime - paidThrough) / Shop.TOKEN_INTERVAL)
	local expired = mirrorSurges(player, data, now)
	if earned > 0 or expired then
		StateService.mutate(player, function(profile)
			if earned > 0 then
				profile.tokens += earned
				profile.tokenTick = now
				profile.counters[key] = paidThrough + earned * Shop.TOKEN_INTERVAL
			end
		end)
	end
end

function ShopService.init()
	Net.setupServer()
	MarketplaceService.ProcessReceipt = processReceipt
	table.insert(connections, Net.event("ShopPurchase").OnServerEvent:Connect(prompt))
	table.insert(connections, Net.event("TokenPurchase").OnServerEvent:Connect(spend))
	table.insert(connections, Net.event("PinCurrency").OnServerEvent:Connect(pinCurrency))
	table.insert(
		connections,
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(ShopPasses.purchaseFinished)
	)
	local loaded = StateService.loaded:Connect(function(player)
		local data = StateService.get(player)
		if data then
			ShopPasses.attach(player)
			tickTokensAndSurges(player, data, os.time())
		end
	end)
	local leaving = StateService.removing:Connect(function(player)
		ShopPasses.remove(player)
		lastUse[player] = nil
	end)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			lastUse[player] = nil
		end)
	)
	game:BindToClose(function()
		stopped = true
		loaded:Disconnect()
		leaving:Disconnect()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
end

function ShopService.start()
	while not stopped do
		task.wait(1)
		ShopPasses.tick(os.clock())
		local now = os.time()
		for _, player in Players:GetPlayers() do
			local data = StateService.get(player)
			if data then
				tickTokensAndSurges(player, data, now)
			else
				mirrorBanner(player, now, nil, nil)
			end
		end
	end
end

return ShopService
