--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

type PlayerStub = { Parent: unknown }
type Handler = (PlayerStub, ...unknown) -> ()
local connection = { Disconnect = function() end }
local players = { PlayerRemoving = {
	Connect = function()
		return connection
	end,
} }
local player: PlayerStub = { Parent = players }
local clock = 100
local profile = Modules.ProfileSchema.new(123)
local writes = 0
local handlers: { [string]: Handler } = {}
local replies: { [string]: unknown } = {}
local state = {
	get = function(target: PlayerStub)
		return if target == player then profile else nil
	end,
	getStats = function()
		return { autoAscendUnlocked = false }
	end,
	mutate = function(target: PlayerStub, update: (Types.ProfileData) -> ())
		assert(target == player, "Only the caller's profile can change")
		writes += 1
		update(profile)
	end,
	canAfford = function(_: PlayerStub, currency: Types.CurrencyId, cost: Types.BigNum)
		return Modules.BigNum.gte(profile.currencies[currency], cost)
	end,
	offlineEarned = {
		Connect = function()
			return connection
		end,
	},
}
local shared = {
	Util = { BigNum = Modules.BigNum, Signal = {} },
	Config = Modules.Config,
	Formulas = Modules.Formulas,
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
					assert(target == player, "Only the caller receives the reply")
					replies[name] = payload
				end,
			}
		end,
	},
}

local economy = luau.load(fs.readFile("src/server/Systems/EconomyService.luau"), {
	debugName = "EconomyService",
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
		require = function(module: unknown)
			return module
		end,
	},
})()
economy.init()

local function setting(key: unknown, value: unknown, ...: unknown)
	clock += 1
	handlers.SetSetting(player, key, value, ...)
end

setting("screenShake", false)
setting("screenShakeIntensity", 0.41)
assert(not profile.settings.screenShake and profile.settings.screenShakeIntensity == 0.41)
local afterValid = writes
setting("screenShakeIntensity", 0.41)
setting("screenShakeIntensity", "0.20")
setting("screenShakeIntensity", true)
setting("screenShakeIntensity", 0 / 0)
setting("screenShakeIntensity", math.huge)
setting("screenShakeIntensity", -math.huge)
setting("screenShakeIntensity", 0.20, "extra")
setting("screenShake", 1)
setting("screenShake", "true")
setting("screenShake", true, nil)
setting("schemaVersion", true)
setting({}, true)
setting("autoAscend", true)
assert(writes == afterValid, "Invalid, disallowed, and duplicate updates must leave settings alone")

setting("screenShakeIntensity", -0.01)
assert(profile.settings.screenShakeIntensity == 0)
setting("screenShakeIntensity", 2)
assert(profile.settings.screenShakeIntensity == 1)
setting("reducedEffects", true)
assert(profile.settings.reducedEffects, "The existing Boolean settings still use the same remote")

clock += 1
for index = 1, 5 do
	handlers.SetSetting(player, "screenShakeIntensity", index / 10)
end
assert(
	profile.settings.screenShakeIntensity == 0.4,
	"The existing four-request burst limit applies"
)
setting("screenShakeIntensity", 0.5)
assert(profile.settings.screenShakeIntensity == 0.5, "The existing bucket refills")

local def = Modules.Config.Upgrades[1]
for level, amount in { "max", "one" } do
	profile.currencies[def.currency] = Modules.Formulas.upgradeCost(def, level - 1)
	handlers.BuyUpgrade(player, def.id, amount)
	local reply = replies.UpgradeBought :: { amount: string, levels: number, newLevel: number }
	assert(reply.amount == amount and reply.levels == 1 and reply.newLevel == level)
end

print("EconomySettings: validated settings, rate limit, and confirmed MAX and Buy 1 modes passed")
