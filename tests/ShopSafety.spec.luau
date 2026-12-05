--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local LeaderboardRules = require("../src/shared/GlobalLeaderboard")
local Types = require("../src/shared/Types")

local B, Schema, Shop = Modules.BigNum, Modules.ProfileSchema, Modules.Shop
local History = Modules.ReceiptHistory

local function loadModule(path: string, environment: { [string]: unknown })
	environment.require = function(value: unknown)
		return value
	end
	return luau.load(fs.readFile("src/server/" .. path .. ".luau"), {
		environment = environment,
	})()
end

local function loadSystem(name: string, environment: { [string]: unknown })
	return loadModule("Systems/" .. name, environment)
end

local function immediate(callback, ...)
	callback(...)
end

local function signal()
	local listeners = {}
	return {
		Connect = function(_, listener)
			table.insert(listeners, listener)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, listener in listeners do
				listener(...)
			end
		end,
	}
end

local function testPlayer(players, id: number)
	local attributes: { [string]: unknown } = {}
	return {
		UserId = id,
		Parent = players,
		attributes = attributes,
		kickText = "",
		GetAttribute = function(_, name: string)
			return attributes[name]
		end,
		SetAttribute = function(_, name: string, value: unknown)
			attributes[name] = value
		end,
		Kick = function(self, reason: string)
			self.kickText = reason
		end,
	}
end

local statePlayers = { PlayerRemoving = signal() }
local player = testPlayer(statePlayers, 17)
local shopConfig = table.clone(Shop)
local essencePass = table.clone(Shop.EssencePass)
essencePass.id = 100
local vip = table.clone(Shop.Passes[6])
assert(vip.key == "vip")
vip.id = 200
shopConfig.Passes = { essencePass, vip }
shopConfig.EssencePass = essencePass

local request = signal()
local payload: Types.ClientState? = nil
local stateShared = {
	Config = { Shop = shopConfig },
	Util = { BigNum = B, Signal = { new = signal } },
	Net = {
		setupServer = function() end,
		event = function(name: string)
			if name == "RequestSnapshot" then
				return { OnServerEvent = request }
			end
			assert(name == "StateSnapshot")
			return {
				FireClient = function(_, target, snapshot: Types.ClientState)
					assert(target == player)
					payload = snapshot
				end,
			}
		end,
	},
	Formulas = Modules.Formulas,
	GlobalLeaderboard = LeaderboardRules,
	Stats = Modules.Stats,
	ProfileSchema = Schema,
	Types = Types,
}

local wallTime, clock = 1000, 0
local osMock = {
	time = function()
		return wallTime
	end,
	clock = function()
		return clock
	end,
}
local stateAttach, stateDetach
local services: { [string]: unknown } = {
	Players = statePlayers,
	ReplicatedStorage = { Shared = stateShared },
}
local gameMock = {
	GetService = function(_, name: string)
		return services[name]
	end,
	BindToClose = function() end,
}
local state = loadSystem("StateService", {
	game = gameMock,
	os = osMock,
	task = { wait = coroutine.yield },
	Instance = {
		new = function()
			return { Destroy = function() end }
		end,
	},
	workspace = {
		GetServerTimeNow = function()
			return wallTime
		end,
	},
	script = {
		Parent = {
			DataService = {
				bindLifecycle = function(attach, detach)
					stateAttach, stateDetach = attach, detach
				end,
			},
		},
	},
})
state.init()

local passFailures, essenceQueries, interrupt = true, 0, false
local passes
services.MarketplaceService = {
	UserOwnsGamePassAsync = function(_, _, id: number)
		if id == 100 then
			essenceQueries += 1
			if passFailures then
				error("Marketplace unavailable")
			end
			if interrupt then
				interrupt = false
				passes.purchaseFinished(player, 200, true)
				return false
			end
		end
		return true
	end,
}
passes = loadSystem("ShopPasses", {
	game = gameMock,
	os = osMock,
	task = { spawn = immediate },
	script = { Parent = { StateService = state } },
})

local data = Schema.new(900)
local base = Modules.Formulas.offlineEarnings(data, Modules.Stats.compute(data, 1000), 100)
data.purchases.testReceipt = 900
data.robuxSpent = 125
stateAttach(player, data)
passes.attach(player)
request:Fire(player)
local privateCheck = (assert(payload).data :: unknown) :: { [string]: unknown }
assert(
	privateCheck.purchases == nil
		and privateCheck.robuxSpent == nil
		and privateCheck.offlineEssencePending == nil
)
assert(player.attributes.RobuxSpent == 125)
assert(B.eq(data.essenceLifetime, base) and B.eq(assert(data.offlineEssencePending), base))
local pendingReload = assert(Schema.migrate(Schema.snapshot(data, wallTime)))
assert(
	B.eq(assert(pendingReload.offlineEssencePending), base),
	"A saved outage can be settled on rejoin"
)

passes.tick(clock)
assert(essenceQueries == 1 and not passes.owns(player, "doubleEssence"))
clock = Shop.PASS_RETRY_INTERVAL - 1
passes.tick(clock)
assert(essenceQueries == 1)
clock += 1
passFailures = false
interrupt = true
passes.tick(clock)
assert(
	essenceQueries == 2 and passes.owns(player, "vip") and not passes.owns(player, "doubleEssence")
)
assert(data.offlineEssencePending ~= nil, "A canceled check cannot settle the pending award")
clock += Shop.PASS_RETRY_INTERVAL - 1
passes.tick(clock)
assert(essenceQueries == 2)
clock += 1
passes.tick(clock)
assert(essenceQueries == 3 and passes.owns(player, "doubleEssence"))
assert(data.offlineEssencePending == nil and B.eq(data.essenceLifetime, B.mulNum(base, 2)))
clock += Shop.PASS_RETRY_INTERVAL
passes.tick(clock)
assert(essenceQueries == 3, "Healthy checks use the regular refresh interval")
state.resolveOfflineEssence(player, 2)
assert(B.eq(data.essenceLifetime, B.mulNum(base, 2)), "The offline top-up can only settle once")

local paidCounter = assert(Shop.LuckSurge.paidSecondsCounter)
local tokenCounter = Shop.LuckSurge.counter
state.mutate(player, function(profile)
	profile.counters[paidCounter] = 90
	profile.counters[tokenCounter] = wallTime + 10
end)
local stateLoop = coroutine.create(state.start)
assert(coroutine.resume(stateLoop))
local function advance(seconds: number)
	clock += seconds
	wallTime += seconds
	assert(coroutine.resume(stateLoop))
end
advance(7)
assert(data.counters[paidCounter] == 90)
advance(6)
assert(data.counters[paidCounter] == 87)
clock += 2
wallTime += 2
stateDetach(player)
local saved = Schema.snapshot(data, wallTime)
assert(saved.counters[paidCounter] == 85, "Clean departure saves the remaining online time")
wallTime += 7200
local rejoined = assert(Schema.migrate(saved))
stateAttach(player, rejoined)
assert(rejoined.counters[paidCounter] == 85)
assert(Modules.Stats.surgeExpiry(rejoined, Shop.LuckSurge, wallTime) == wallTime + 85)
advance(85)
assert(rejoined.counters[paidCounter] == 0)
assert(Modules.Stats.surgeExpiry(rejoined, Shop.LuckSurge, wallTime) <= wallTime)

local essenceSurge = Shop.Surges[2]
local paidEssence = assert(essenceSurge.paidSecondsCounter)
local savedPerk = Schema.new(wallTime - 100)
local baseline =
	Modules.Formulas.offlineEarnings(savedPerk, Modules.Stats.compute(savedPerk, wallTime), 100)
savedPerk.counters[Shop.perkCounter("doubleEssence")] = 1
savedPerk.counters[paidEssence] = 50
stateDetach(player)
stateAttach(player, savedPerk)
passes.attach(player)
assert(passes.owns(player, "doubleEssence"))
assert(savedPerk.offlineEssencePending == nil)
assert(B.eq(savedPerk.essenceLifetime, B.mulNum(baseline, 2)))
advance(10)
assert(savedPerk.counters[paidEssence] == 40)

local eligibilityCalls = 0
local policyResponse: boolean? = nil
services.PolicyService = {
	GetPolicyInfoForPlayerAsync = function()
		eligibilityCalls += 1
		if policyResponse == nil then
			error("Temporarily unavailable")
		end
		return { ArePaidRandomItemsRestricted = policyResponse }
	end,
}
local eligibility = loadSystem("ShopEligibility", {
	game = gameMock,
	os = osMock,
	task = { spawn = immediate },
})
eligibility.attach(player)
eligibility.tick(clock)
assert(eligibilityCalls == 1 and not eligibility.allowsRuneOdds(player))
advance(Shop.POLICY_RETRY_INTERVAL - 1)
eligibility.tick(clock)
assert(eligibilityCalls == 1)
policyResponse = false
advance(1)
eligibility.tick(clock)
assert(eligibilityCalls == 2 and eligibility.allowsRuneOdds(player))
assert(player.attributes[Shop.RUNE_ODDS_POLICY_ATTRIBUTE] == true)
eligibility.remove(player)
assert(not eligibility.allowsRuneOdds(player))
policyResponse = true
eligibility.attach(player)
eligibility.tick(clock)
assert(not eligibility.allowsRuneOdds(player))
assert(player.attributes[Shop.RUNE_ODDS_POLICY_ATTRIBUTE] == false)

type Stored = {
	data: Types.ProfileData,
	lock: { jobId: string, token: string, timestamp: number }?,
	leaderboardResetPending: boolean?,
	freshReset: boolean?,
}
local function dataHarness(studio: boolean)
	local db: { [string]: Stored } = {}
	local scores: { [string]: { [string]: number } } = {}
	local loadedProfiles: { [number]: Types.ProfileData } = {}
	local players = {
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
		GetPlayers = function()
			return {}
		end,
	}
	local time = 1000
	local writesFail = false
	local clearFails = false
	local loop: thread? = nil
	local store = {
		UpdateAsync = function(_, key: string, transform): Stored?
			if writesFail then
				error("Write temporarily failed")
			end
			local updated: Stored? = transform(db[key])
			if updated then
				db[key] = {
					data = Schema.snapshot(updated.data, updated.data.lastOnline),
					lock = updated.lock,
					leaderboardResetPending = updated.leaderboardResetPending,
					freshReset = updated.freshReset,
				}
			end
			return updated
		end,
	}
	local dataServices: { [string]: unknown } = {
		Players = players,
		ReplicatedStorage = {
			Shared = {
				Config = Modules.Config,
				GlobalLeaderboard = LeaderboardRules,
				ProfileSchema = Schema,
				ReceiptHistory = History,
				Types = Types,
			},
		},
		RunService = {
			IsStudio = function()
				return studio
			end,
		},
		HttpService = {
			GenerateGUID = function()
				return "new-session"
			end,
		},
		DataStoreService = {
			GetDataStore = function()
				return store
			end,
			GetRequestBudgetForRequestType = function()
				return 100
			end,
			GetOrderedDataStore = function(_, name: string)
				local values = scores[name] or {}
				scores[name] = values
				return {
					SetAsync = function(_, key: string, score: number)
						values[key] = score
					end,
					RemoveAsync = function(_, key: string)
						if clearFails and name == "EssenceGlobal_Overall_v1" then
							error("Ordered store unavailable")
						end
						values[key] = nil
					end,
				}
			end,
		},
	}
	local baseEnvironment = {
		game = {
			JobId = "current-server",
			GameId = if studio then 0 else 123,
			GetService = function(_, name: string)
				return dataServices[name]
			end,
			BindToClose = function() end,
		},
		os = {
			time = function()
				return time
			end,
			clock = function()
				return time
			end,
		},
		task = {
			spawn = immediate,
			defer = immediate,
			wait = function()
				if coroutine.running() == loop then
					coroutine.yield()
				end
			end,
		},
		warn = function() end,
		Enum = { DataStoreRequestType = { OrderedWrite = "OrderedWrite" } },
	}
	local persistence: { [string]: unknown } = {}
	for _, module in { "LeaderboardStore", "ProfileStore", "ProfileReset" } do
		local env: { [string]: unknown } = table.clone(baseEnvironment)
		env.script = { Parent = persistence }
		persistence[module] = loadModule("Persistence/" .. module, env)
	end
	local env: { [string]: unknown } = table.clone(baseEnvironment)
	env.script = { Parent = { Parent = { Persistence = persistence } } }
	local api = loadSystem("DataService", env)
	api.bindLifecycle(function(subject, profile)
		loadedProfiles[subject.UserId] = profile
	end, function(subject)
		loadedProfiles[subject.UserId] = nil
	end)
	api.init()
	loop = coroutine.create(api.start)
	assert(coroutine.resume(loop))
	return {
		api = api,
		db = db,
		scores = scores,
		players = players,
		loaded = loadedProfiles,
		failWrites = function(value: boolean)
			writesFail = value
		end,
		failClear = function(value: boolean)
			clearFails = value
		end,
		tick = function(value: number)
			time = value
			assert(coroutine.resume(loop))
		end,
	}
end

local live = dataHarness(false)
live.db.player_1 =
	{ data = Schema.new(900), lock = { jobId = "old", token = "old", timestamp = 701 } }
local lockedPlayer = testPlayer(live.players, 1)
live.players.PlayerAdded:Fire(lockedPlayer)
assert(lockedPlayer.kickText ~= "" and live.loaded[1] == nil, "A 299-second lock is still active")

local original = Schema.new(900)
for index = 1, Shop.RECEIPT_HISTORY_LIMIT do
	original.purchases["old-" .. index] = index
end
live.db.player_2 = { data = original, lock = { jobId = "old", token = "old", timestamp = 700 } }
local livePlayer = testPlayer(live.players, 2)
live.players.PlayerAdded:Fire(livePlayer)
local liveData = assert(live.loaded[2], "A five-minute-old lease can be recovered")
assert(live.db.player_2.lock.timestamp == 1000)
liveData.purchases.latest = 1000
live.failWrites(true)
assert(not live.api.saveReceipt(livePlayer, "latest"))
assert(liveData.purchases["old-1"] == 1 and live.db.player_2.data.purchases["old-1"] == 1)
assert(live.db.player_2.data.purchases.latest == nil)
live.failWrites(false)
assert(live.api.saveReceipt(livePlayer, "latest"))
assert(liveData.purchases.latest == 1000 and liveData.purchases["old-1"] == nil)
assert(
	live.db.player_2.data.purchases["old-1"] == nil
		and live.db.player_2.data.purchases["old-2"] == 2
)
live.tick(1060)
assert(live.db.player_2.lock.timestamp == 1060, "Autosave renews the five-minute lease")

-- The reset commits the fresh profile before removing scores. Its durable marker
-- makes a partial OrderedDataStore failure recoverable without reviving old scores.
liveData.playTime = 250
liveData.robuxSpent = 300
liveData.ascensions = 2
liveData.rebirthsLifetime = 4
liveData.currencies.essence = B.new(1000000)
LeaderboardRules.accrue(liveData.counters, 80, 1120)
live.tick(1120)
assert(live.scores.EssenceGlobal_Daily_v1["2"] == 80)
assert(live.scores.EssenceGlobal_Overall_v1["2"] == 250)
assert(live.scores.EssenceGlobal_Ascensions_v1["2"] == 2)
assert(live.scores.EssenceGlobal_Rebirths_v1["2"] == 4)
assert(live.scores.EssenceGlobal_Robux_v1["2"] == 300)
live.db.player_1.lock.timestamp = 1119
local resetLocked, lockedReason = live.api.resetProfile(1)
assert(not resetLocked and lockedReason == "active elsewhere")

live.failClear(true)
local reset, resetProblem = live.api.resetProfile(2)
assert(reset and resetProblem == "leaderboard cleanup pending")
local wiped = live.db.player_2
assert(wiped.leaderboardResetPending and wiped.freshReset and wiped.lock == nil)
assert(livePlayer.kickText ~= "" and live.loaded[2] == nil)
assert(wiped.data.playTime == 0 and wiped.data.robuxSpent == 0 and wiped.data.rebirthsLifetime == 0)
assert(B.isZero(wiped.data.currencies.essence) and wiped.data.purchases.latest == 1000)
assert(live.scores.EssenceGlobal_Overall_v1["2"] == 250)
assert(live.scores.EssenceGlobal_Robux_v1["2"] == nil)
live.players.PlayerRemoving:Fire(livePlayer)

local retryPlayer = testPlayer(live.players, 2)
live.players.PlayerAdded:Fire(retryPlayer)
assert(retryPlayer.kickText ~= "" and live.loaded[2] == nil, "Pending cleanup blocks play")
assert(live.db.player_2.leaderboardResetPending == true and live.db.player_2.lock == nil)
live.failClear(false)
live.tick(1200)
local freshPlayer = testPlayer(live.players, 2)
live.players.PlayerAdded:Fire(freshPlayer)
local freshData = assert(live.loaded[2])
assert(freshData.lastOnline == 1200, "A reset cannot accumulate offline income before first load")
assert(
	live.api.saveReceipt(freshPlayer, "latest"),
	"A confirmed pre-reset receipt is not granted twice"
)
for _, board in live.scores do
	assert(board["2"] == nil)
end
assert(live.db.player_2.leaderboardResetPending == nil and live.db.player_2.freshReset == nil)

local offline = Schema.new(900)
offline.playTime = 10
live.db.player_3 = { data = offline }
local resetOffline, offlineFailure = live.api.resetProfile(3)
assert(resetOffline and offlineFailure == nil and live.db.player_3.data.playTime == 0)
assert(live.db.player_3.lock == nil and not live.db.player_3.leaderboardResetPending)

local studio = dataHarness(true)
local dev = testPlayer(studio.players, 1)
assert(not studio.api.saveReceipt(dev, "studio-receipt"))
studio.players.PlayerAdded:Fire(dev)
assert(not studio.api.saveReceipt(dev, "studio-receipt"), "Studio still requires a grant marker")
studio.loaded[1].purchases["studio-receipt"] = 1000
assert(studio.api.saveReceipt(dev, "studio-receipt"))
studio.players.PlayerRemoving:Fire(dev)
local devRejoined = testPlayer(studio.players, 1)
studio.players.PlayerAdded:Fire(devRejoined)
assert(studio.loaded[1].purchases["studio-receipt"] == 1000)
assert(studio.api.saveReceipt(devRejoined, "studio-receipt"))

local batch: History.History = {}
for index = 1, Shop.RECEIPT_HISTORY_LIMIT + 1 do
	batch[tostring(index)] = index
end
History.prune(batch, { ["1"] = 1 }, { ["1"] = 1 })
assert(batch["1"] == 1 and batch["2"] == 2, "In-flight and unconfirmed records are protected")
History.prune(batch, { ["1"] = 1 })
assert(batch["1"] == nil and batch["2"] == 2)

print(
	"Shop safety: ownership retries, offline bonus, receipt privacy and retention, paused timers, leases, and Studio passed"
)
