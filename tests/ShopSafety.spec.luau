--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

local B, Schema, Shop = Modules.BigNum, Modules.ProfileSchema, Modules.Shop
local History = Modules.ReceiptHistory

local function loadSystem(name: string, environment: { [string]: unknown })
	environment.require = function(value: unknown)
		return value
	end
	return luau.load(fs.readFile("src/server/Systems/" .. name .. ".luau"), {
		environment = environment,
	})()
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

type Stored =
	{ data: Types.ProfileData, lock: { jobId: string, token: string, timestamp: number }? }
local function dataHarness(studio: boolean)
	local db: { [string]: Stored } = {}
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
		},
	}
	local api = loadSystem("DataService", {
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
	})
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
		players = players,
		loaded = loadedProfiles,
		failWrites = function(value: boolean)
			writesFail = value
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
