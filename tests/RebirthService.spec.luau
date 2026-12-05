--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

type PlayerStub = { Parent: unknown }
type Handler = (PlayerStub, ...unknown) -> ()

local B, C, F = Modules.BigNum, Modules.Config, Modules.Formulas
local handlers: { [string]: Handler } = {}
local profile = Modules.ProfileSchema.new(100)
local clock = 100
local writes = 0
local resets: { string } = {}
local reveals: { Types.RebirthResult } = {}
local ascensions: { Types.AscensionResult } = {}
local loaded = false
local closing = false
local connection = { Disconnect = function() end }
local event = {
	Connect = function()
		return connection
	end,
}
local players = { PlayerRemoving = event }
local player: PlayerStub = { Parent = players }
local other: PlayerStub = { Parent = players }

local state = {
	get = function(target: PlayerStub)
		return if target == player and loaded then profile else nil
	end,
	getStats = function(target: PlayerStub)
		return if target == player and loaded then Modules.Stats.compute(profile, 100) else nil
	end,
	canAfford = function(target: PlayerStub, currency: Types.CurrencyId, cost: Types.BigNum)
		return target == player and loaded and B.gte(profile.currencies[currency], cost)
	end,
	mutate = function(target: PlayerStub, update: (Types.ProfileData) -> ())
		assert(target == player and loaded)
		if closing then
			return
		end
		writes += 1
		update(profile)
	end,
	offlineEarned = event,
	progressReset = {
		Fire = function(_: unknown, target: PlayerStub, kind: string)
			assert(target == player)
			table.insert(resets, kind)
		end,
	},
}
local config = table.clone(C)
config.AscensionTree = {
	byId = {
		keep_rebirth = { effect = { kind = "keepBoard", board = "ascension" } },
		keep_essence = { effect = { kind = "keepBoard", board = "essence" } },
	},
}
local shared = {
	Util = { BigNum = B, Signal = {} },
	Config = config,
	Formulas = F,
	ProfileSchema = Modules.ProfileSchema,
	Types = Types,
	Net = {
		setupServer = function() end,
		event = function(name: string)
			return {
				OnServerEvent = {
					Connect = function(_: unknown, handler: Handler)
						handlers[name] = handler
						return connection
					end,
				},
				FireClient = function(_: unknown, target: PlayerStub, payload: unknown)
					assert(target == player)
					if name == "Rebirthed" then
						table.insert(reveals, payload :: Types.RebirthResult)
					elseif name == "Ascended" then
						table.insert(ascensions, payload :: Types.AscensionResult)
					end
				end,
			}
		end,
	},
}

for _, system in { "Rebirth", "EconomyService" } do
	local module = luau.load(fs.readFile(`src/server/Systems/{system}.luau`), {
		debugName = system,
		environment = {
			game = {
				GetService = function(_: unknown, name: string)
					return if name == "Players" then players else { Shared = shared }
				end,
				BindToClose = function() end,
			},
			script = { Parent = { StateService = state } },
			os = {
				clock = function()
					return clock
				end,
			},
			require = function(value: unknown)
				return value
			end,
		},
	})()
	module.init()
end

local function rebirth(...: unknown)
	clock += 1
	handlers.Rebirth(player, ...)
end

rebirth()
loaded = true
profile.essenceThisAscension = F.ascendRequirement(0)
profile.currencies.essence = B.sub(F.rebirthRequirement(0), B.one())
rebirth()
assert(writes == 0 and #reveals == 0, "Only the carried balance can meet the requirement")

profile.currencies.essence = F.rebirthRequirement(0)
handlers.Rebirth(other)
rebirth(nil)
assert(writes == 0 and #reveals == 0, "The request has no client-selected data")
handlers.Rebirth(player)
assert(writes == 0, "Rapid requests are throttled")

profile.currencies.essence = F.rebirthCost(0, 100)
closing = true
rebirth()
assert(writes == 0 and #reveals == 0, "A closing profile never acknowledges an uncommitted reset")
closing = false
rebirth()
assert(writes == 1 and resets[1] == "rebirth")
assert(
	reveals[1].count == 100 and reveals[1].rebirths == 100 and reveals[1].rebirthsLifetime == 100
)
assert(B.eq(reveals[1].points, B.new(100)))
assert(B.eq(profile.currencies.shards, B.new(100)))
assert(B.isZero(profile.currencies.essence))
rebirth()
assert(writes == 1 and #reveals == 1, "A repeated request checks the new balance and price")

local function buy(id: string, mode: string)
	clock += 1
	handlers.BuyUpgrade(player, id, mode)
end
buy("asc_essence", "one")
assert(
	profile.upgrades.asc_essence == 1
		and math.abs(B.toNumber(profile.currencies.shards) - 99) < 1e-10
)
buy("asc_magnet", "max")
assert((profile.upgrades.asc_magnet or 0) > 1)
local pointsAfterPurchase = profile.currencies.shards

handlers.Ascend(player)
assert(profile.rebirths == 0 and profile.rebirthsLifetime == 100 and resets[2] == "ascend")
assert(ascensions[1].ascensions == 1 and ascensions[1].multiplier == F.ascensionMultiplier(1))
assert(profile.upgrades.asc_magnet == nil and B.eq(profile.currencies.shards, pointsAfterPurchase))
handlers.Ascend(player)
assert(#ascensions == 1, "One request advances one step and clears the earned requirement")

clock += 1
profile.ascensionTree.keep_rebirth = true
profile.ascensionTree.keep_essence = true
profile.upgrades.asc_magnet = 2
profile.upgrades.ess_value = 3
profile.essenceThisAscension = F.ascendRequirement(1)
handlers.Ascend(player)
assert(ascensions[2].ascensions == 2)
assert(profile.upgrades.asc_magnet == 2 and profile.upgrades.ess_value == 3)
assert(profile.ascensionTree.keep_rebirth and profile.ascensionTree.keep_essence)

profile.currencies.essence = F.rebirthRequirement(0)
rebirth()
profile.ascensions = C.TRANSCEND_MIN_ASCENSIONS
profile.essenceThisAscension = F.transcendRequirement(profile.transcendences)
profile.zones.rift = true
handlers.Transcend(player)
assert(profile.rebirths == 0 and profile.rebirthsLifetime == 101 and resets[5] == "transcend")
assert(profile.upgrades.asc_magnet == 2 and B.gt(profile.currencies.shards, pointsAfterPurchase))

print("RebirthService: wallet gate, request shape, rate limit, reveal, and prestige resets passed")
