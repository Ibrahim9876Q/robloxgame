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
local loaded = false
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
	getStats = function()
		return Modules.Stats.compute(profile, 100)
	end,
	canAfford = function(target: PlayerStub, currency: Types.CurrencyId, cost: Types.BigNum)
		return target == player and loaded and B.gte(profile.currencies[currency], cost)
	end,
	mutate = function(target: PlayerStub, update: (Types.ProfileData) -> ())
		assert(target == player and loaded)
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
local shared = {
	Util = { BigNum = B, Signal = {} },
	Config = C,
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

rebirth()
assert(writes == 1 and resets[1] == "rebirth")
assert(reveals[1].rebirths == 1 and reveals[1].multiplier == F.rebirthMultiplier(1))
assert(B.isZero(profile.currencies.essence))
rebirth()
assert(writes == 1 and #reveals == 1, "A repeated request checks the new balance and price")

handlers.Ascend(player)
assert(profile.rebirths == 0 and profile.rebirthsLifetime == 1 and resets[2] == "ascend")

profile.currencies.essence = F.rebirthRequirement(0)
rebirth()
profile.ascensions = C.TRANSCEND_MIN_ASCENSIONS
profile.essenceThisAscension = B.new(C.TRANSCEND_ESSENCE_REQUIREMENT)
profile.zones.rift = true
handlers.Transcend(player)
assert(profile.rebirths == 0 and profile.rebirthsLifetime == 2 and resets[4] == "transcend")

print("RebirthService: wallet gate, request shape, rate limit, reveal, and prestige resets passed")
