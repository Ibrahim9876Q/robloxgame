--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local BigNum = Modules.BigNum
local Types = require("../src/shared/Types")

local function load(path: string, scriptTree: { [string]: unknown }, gameTree: unknown?): unknown
	return luau.load(fs.readFile(path), {
		debugName = path,
		environment = {
			script = scriptTree,
			game = gameTree,
			require = function(module: unknown)
				return module
			end,
		},
	})()
end

local progress = load("src/shared/Util/ProgressFraction.luau", {
	Parent = { BigNum = BigNum, Parent = { Types = Types } },
}) :: typeof(require("../src/shared/Util/ProgressFraction"))
local read = progress.read
local goal = BigNum.new(1e29)
assert(math.abs(read(BigNum.new(1e12), goal) - 12 / 29) < 1e-12)
assert(read(BigNum.zero(), goal, true) == 0)
assert(read(BigNum.new(0.5), goal, true) == 0)
assert(read(BigNum.one(), goal, true) == 0)
assert(read(goal, goal, true) == 1)
assert(read(BigNum.new(1e30), goal, true) == 1)
assert(read(BigNum.new(4), BigNum.new(16)) == 0.25)
assert(math.abs(read(BigNum.new(4), BigNum.new(16), true) - 0.5) < 1e-12)
assert(read(BigNum.new(0.25), BigNum.new(0.5), true) == 0.5)
assert(read(BigNum.fromParts(1, 500), BigNum.fromParts(1, 1000), true) == 0.5)

local ascend = progress.ascension
local ascensionGoal = BigNum.new(1e8)
local sample = ascend(BigNum.new(7000), ascensionGoal)
assert(math.abs(sample - 0.075) < 0.001)
assert(ascend(BigNum.zero(), ascensionGoal) == 0)
assert(ascend(BigNum.one(), ascensionGoal) == 0)
assert(ascend(ascensionGoal, ascensionGoal) == 1)
assert(ascend(BigNum.new(1e9), ascensionGoal) == 1)
local previous = 0
for _, essence in { 10, 100, 7000, 1e6, 1e7, 9e7, 9.9e7, 1e8 } do
	local fraction = ascend(BigNum.new(essence), ascensionGoal)
	assert(fraction > previous)
	previous = fraction
end
assert(ascend(BigNum.new(9e7), ascensionGoal) > 0.97)
local late = ascend(BigNum.fromParts(1, 500), BigNum.fromParts(1, 1000))
assert(math.abs(late - 0.5 ^ 3.54) < 1e-12)

local runes = load("src/shared/RuneFormulas.luau", {
	Parent = { Config = Modules.Config, Types = Types },
}) :: typeof(require("../src/shared/RuneFormulas"))
for _, def in Modules.Config.Runes do
	local count = runes.runeCapCount(def)
	local previousHasUncappedBoost = false
	for _, boost in def.boosts do
		assert(runes.runeBoostCapped(def, boost, count), def.id .. " cap is too low")
		previousHasUncappedBoost = previousHasUncappedBoost
			or not runes.runeBoostCapped(def, boost, count - 1)
	end
	assert(previousHasUncappedBoost, def.id .. " cap is too high")
	if def.id == "dawn" then
		assert(count == 1600)
	end
end

local names = require("../src/client/UI/StatNames")
local effectText = load(
	"src/client/UI/UpgradeEffectText.luau",
	{ Parent = { StatNames = names } },
	{
		GetService = function()
			return { Shared = { Util = { BigNum = BigNum }, Types = Types } }
		end,
	}
) :: (Types.UpgradeEffect, number, number) -> string
local multiplier: Types.UpgradeEffect = { stat = "energyMult", kind = "mult", perLevel = 1.18 }
local additive: Types.UpgradeEffect = { stat = "runeBulk", kind = "add", perLevel = 1 }
local unlock: Types.UpgradeEffect = { stat = "autoAscend", kind = "unlock", perLevel = 1 }
assert(effectText(multiplier, 4, 25) == "Energy  x1.94 → x2.29")
assert(effectText(additive, 0, 10) == "Rune Bulk  +0 → +1")
assert(effectText(additive, 10, 10) == "Rune Bulk  +10 → MAX")
assert(effectText(additive, 22, 10) == "Rune Bulk  +10 → MAX")
assert(effectText(unlock, 0, 1) == "Auto Ascend  OFF → ON")
assert(effectText(unlock, 1, 1) == "Auto Ascend  ON → MAX")

print("UI progress, rune caps, and upgrade effects passed")
