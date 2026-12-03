--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Color3 = require("@lune/roblox").Color3

-- Supply the Roblox module tree to the same source files used in Studio.
local function loadModule(path: string, scriptTree: { [string]: unknown }): unknown
	return luau.load(fs.readFile("src/shared/" .. path .. ".luau"), {
		debugName = path,
		environment = {
			script = scriptTree,
			Color3 = Color3,
			require = function(module: unknown)
				return module
			end,
		},
	})()
end

local types = {}
local configTree: { [string]: unknown } = { Parent = { Types = types } }
for _, name in
	{
		"Currencies",
		"EssenceTiers",
		"Fields",
		"RuneMilestones",
		"Runes",
		"Titles",
		"Upgrades",
		"Zones",
	}
do
	configTree[name] = loadModule("Config/" .. name, { Parent = { Parent = { Types = types } } })
end
local config = loadModule("Config/init", configTree)
local bigNum = loadModule("Util/BigNum", { Parent = { Parent = { Types = types } } })
local sharedTree: { [string]: unknown } =
	{ Types = types, Config = config, Util = { BigNum = bigNum } }
local formulas = loadModule("Formulas", { Parent = sharedTree })

sharedTree.Formulas = formulas
local statsModule = loadModule("Stats", { Parent = sharedTree })

type Big = { m: number, e: number }
type Profile = {
	upgrades: { [string]: number },
	runes: { [string]: number },
	runesOpenedTotal: number,
	titles: { [string]: number },
	equippedTitle: string?,
	ascensions: number,
	essenceThisAscension: Big,
}
type Derived = {
	essenceTier: number,
	essenceValue: Big,
	spawnInterval: number,
	spawnAmount: number,
	fieldCapacity: number,
	collectRange: number,
	walkSpeed: number,
	magnetInterval: number?,
	shardGain: Big,
	canAscend: boolean,
	ascendRequirement: Big,
	aetherGain: Big,
	canTranscend: boolean,
	energyPerSecond: Big,
	runeInterval: number,
	runeBulk: number,
	runeLuck: number,
	runeDustMult: number,
	titleLuck: number,
	titleRollCooldown: number,
	keepSpawnUpgrades: boolean,
	keepEssenceUpgrades: boolean,
	autoAscendUnlocked: boolean,
	multipliers: { [string]: number },
}
local B = bigNum :: { new: (number) -> Big, toNumber: (Big) -> number }
local S = statsModule :: { compute: (Profile) -> Derived }
local C = config :: {
	BASE_ESSENCE_VALUE: number,
	BASE_SPAWN_INTERVAL: number,
	BASE_SPAWN_AMOUNT: number,
	BASE_FIELD_CAPACITY: number,
	BASE_COLLECT_RANGE: number,
	BASE_WALK_SPEED: number,
	BASE_ENERGY_PER_SECOND: number,
	BASE_RUNE_INTERVAL: number,
	BASE_RUNE_BULK: number,
	BASE_TITLE_COOLDOWN: number,
	MAGNET_BASE_INTERVAL: number,
	MAGNET_STEP: number,
	MIN_SPAWN_INTERVAL: number,
	MIN_RUNE_INTERVAL: number,
	MAX_FIELD_CAPACITY: number,
	ASCEND_REQUIREMENT: number,
	ASCEND_SHARD_DIVISOR: number,
	ASCEND_SHARD_EXPONENT: number,
	TRANSCEND_ESSENCE_REQUIREMENT: number,
	TRANSCEND_MIN_ASCENSIONS: number,
	TITLE_INDEX_BONUS: number,
	RUNE_INDEX_BONUS: number,
	Runes: { { id: string, stat: string, perStack: number } },
	Upgrades: { { id: string, effect: { stat: string, kind: string, perLevel: number } } },
	EssenceTiers: { { valueMult: number } },
}

local effects: { [string]: number } = {}
for _, def in C.Upgrades do
	effects[def.id] = def.effect.perLevel
end

local function close(actual: number, expected: number)
	assert(
		math.abs(actual - expected) <= 1e-10 * math.max(1, math.abs(expected)),
		`Expected {expected}, got {actual}`
	)
end

local data: Profile = {
	upgrades = {},
	runes = {},
	runesOpenedTotal = 0,
	titles = {},
	ascensions = 0,
	essenceThisAscension = B.new(0),
}
local base = S.compute(data)
assert(
	base.essenceTier == 1 and not base.canAscend and not base.canTranscend,
	"New players should start before prestige"
)
assert(
	not base.magnetInterval and not base.keepSpawnUpgrades and not base.keepEssenceUpgrades,
	"Unlock effects should start disabled"
)
assert(not base.autoAscendUnlocked, "Auto Ascend should start locked")
assert(
	base.spawnInterval == C.BASE_SPAWN_INTERVAL and base.spawnAmount == C.BASE_SPAWN_AMOUNT,
	"Invalid base spawn settings"
)
assert(
	base.fieldCapacity == C.BASE_FIELD_CAPACITY and base.collectRange == C.BASE_COLLECT_RANGE,
	"Invalid base field settings"
)
assert(base.walkSpeed == C.BASE_WALK_SPEED, "Invalid base walk speed")
assert(
	base.runeInterval == C.BASE_RUNE_INTERVAL and base.runeBulk == C.BASE_RUNE_BULK,
	"Invalid base rune settings"
)
assert(base.titleRollCooldown == C.BASE_TITLE_COOLDOWN, "Invalid base title cooldown")
assert(
	base.runeLuck == 1 and base.runeDustMult == 1 and base.titleLuck == 1,
	"Unmodified multipliers should equal one"
)
close(B.toNumber(base.essenceValue), C.BASE_ESSENCE_VALUE)
close(B.toNumber(base.energyPerSecond), C.BASE_ENERGY_PER_SECOND)
close(B.toNumber(base.ascendRequirement), C.ASCEND_REQUIREMENT)
close(base.multipliers.titleIndex, 1)
close(base.multipliers.runeIndex, 1)

-- Owning an unequipped title counts, while duplicates and nonpositive records do not.
data.titles = { wanderer = 100, emberheart = 1, glimmer = 0, ashen = -1 }
data.runes = { storm = 80, tide = 1, gale = 0, dawn = -1 }
local collection = S.compute(data)
local titleIndex = (1 + C.TITLE_INDEX_BONUS) ^ 2
local runeIndex = (1 + C.RUNE_INDEX_BONUS) ^ 2
close(collection.multipliers.titleIndex, titleIndex)
close(collection.multipliers.runeIndex, runeIndex)
close(B.toNumber(collection.essenceValue), C.BASE_ESSENCE_VALUE * titleIndex * runeIndex)
data.titles.wanderer = 200
data.runes.storm = 160
local duplicates = S.compute(data)
close(duplicates.multipliers.titleIndex, titleIndex)
close(duplicates.multipliers.runeIndex, runeIndex)
close(B.toNumber(duplicates.essenceValue), B.toNumber(collection.essenceValue))
data.titles = {}
data.runes = {}

-- Verify every upgrade line, including the permanent board beyond the first Transcendence.
for _, def in C.Upgrades do
	local effect = def.effect
	local original = base.multipliers[effect.stat]
	data.upgrades[def.id] = 1
	local upgraded = S.compute(data).multipliers[effect.stat]
	data.upgrades[def.id] = nil
	local expected = if effect.kind == "mult"
		then original * effect.perLevel
		elseif effect.kind == "add" then original + effect.perLevel
		else 1
	assert(upgraded > original, `{def.id} should improve its target stat at the first level`)
	close(upgraded, expected)
end

data.upgrades = {
	ess_value = 2,
	ess_spawn = 3,
	ess_bulk = 2,
	ess_capacity = 4,
	ess_range = 1,
	ess_speed = 2,
	asc_essence = 3,
	asc_magnet = 4,
	asc_keepspawn = 1,
	asc_shards = 1,
	asc_range = 2,
	asc_runespeed = 2,
	en_gain = 2,
	en_essence = 1,
	en_runebulk = 1,
	en_luck = 1,
	rn_luck = 2,
	rn_bulk = 2,
	rn_speed = 3,
	rn_dust = 2,
	tr_essence = 1,
	tr_keepess = 1,
	tr_autoasc = 1,
	tr_luck = 2,
	tr_shards = 1,
	tr_aether = 1,
}
data.runes =
	{ dawn = 100, tide = 100, gale = 100, ember = 100, storm = 100, verdant = 100, dusk = 100 }
data.runesOpenedTotal = 1e6
data.titles = { emberheart = 1, wanderer = 25 }
data.equippedTitle = "emberheart"
data.ascensions = C.TRANSCEND_MIN_ASCENSIONS
data.essenceThisAscension = B.new(C.TRANSCEND_ESSENCE_REQUIREMENT)

local combined = S.compute(data)
local tierMultiplier = C.EssenceTiers[5].valueMult
local persistentEssence = effects.asc_essence ^ 3
	* effects.en_essence
	* effects.tr_essence
	* tierMultiplier
local essenceMult = effects.ess_value ^ 2
	* persistentEssence
	* 1.5
	* 2
	* titleIndex
	* (1 + C.RUNE_INDEX_BONUS) ^ 7
assert(
	combined.essenceTier == 5 and combined.canAscend and combined.canTranscend,
	"Prestige should be available at both thresholds"
)
close(combined.multipliers.essenceMult, essenceMult)
close(B.toNumber(combined.essenceValue), C.BASE_ESSENCE_VALUE * essenceMult)
close(combined.spawnInterval, C.BASE_SPAWN_INTERVAL / (effects.ess_spawn ^ 3 * 1.04))
assert(combined.spawnAmount == C.BASE_SPAWN_AMOUNT + 2, "Spawn bulk should include its upgrade")
assert(
	combined.fieldCapacity == C.BASE_FIELD_CAPACITY + 32,
	"Field capacity should include its upgrade"
)
assert(
	combined.collectRange == C.BASE_COLLECT_RANGE + 5,
	"Collect range should include both upgrade boards"
)
assert(combined.walkSpeed == C.BASE_WALK_SPEED + 4, "Walk speed should include its upgrade")
close(
	assert(combined.magnetInterval, "An upgraded magnet should have a pulse interval"),
	C.MAGNET_BASE_INTERVAL - 3 * C.MAGNET_STEP
)
close(combined.runeInterval, C.BASE_RUNE_INTERVAL / (1.25 ^ 2 * 1.15 ^ 3 * 1.2))
assert(
	combined.runeBulk == C.BASE_RUNE_BULK + 1 + 2 + 2 + 5,
	"Rune bulk should include upgrades and cumulative milestones"
)
close(combined.runeLuck, 1.2 ^ 2 * 1.2 * 1.15 * 1.25)
close(combined.runeDustMult, effects.rn_dust ^ 2)
close(combined.titleLuck, effects.en_luck * effects.tr_luck ^ 2 * 1.2)
close(B.toNumber(combined.energyPerSecond), C.BASE_ENERGY_PER_SECOND * effects.en_gain ^ 2 * 1.5)
local shardBase =
	math.floor((C.TRANSCEND_ESSENCE_REQUIREMENT / C.ASCEND_SHARD_DIVISOR) ^ C.ASCEND_SHARD_EXPONENT)
close(B.toNumber(combined.shardGain), shardBase * effects.asc_shards * effects.tr_shards * 1.3)
close(B.toNumber(combined.aetherGain), effects.tr_aether)
assert(
	combined.keepSpawnUpgrades and combined.keepEssenceUpgrades and combined.autoAscendUnlocked,
	"Purchased unlocks should be active"
)
assert(
	data.upgrades.ess_value == 2 and data.runes.dawn == 100 and data.equippedTitle == "emberheart",
	"Computing derived stats should preserve the input profile"
)

-- Temporarily re-target fixture runes to exercise additive stats supported by the contract.
local capacityRune, bulkRune = C.Runes[1], C.Runes[2]
capacityRune.stat = "fieldCapacity"
bulkRune.stat = "runeBulk"
bulkRune.perStack = 0.25
data.runes = { [capacityRune.id] = 1e12, [bulkRune.id] = 35, gale = 1e12 }
data.upgrades.ess_capacity = 500
data.upgrades.ess_value = -10
data.equippedTitle = "missing"
local clamped = S.compute(data)
assert(
	clamped.fieldCapacity == C.MAX_FIELD_CAPACITY and clamped.runeInterval == C.MIN_RUNE_INTERVAL,
	"Large rune bonuses should respect capacity and interval limits"
)
assert(
	clamped.runeBulk == combined.runeBulk + 1,
	"Additive rune bulk should floor the bonus before applying it"
)
close(
	B.toNumber(clamped.essenceValue),
	C.BASE_ESSENCE_VALUE * persistentEssence * titleIndex * (1 + C.RUNE_INDEX_BONUS) ^ 3
)

capacityRune.stat = "spawnSpeed"
data.runesOpenedTotal = 999
local fast = S.compute(data)
assert(
	fast.spawnInterval == C.MIN_SPAWN_INTERVAL,
	"Spawn speed should respect the minimum interval"
)
close(fast.runeLuck, 1.2 ^ 2)
print("Stats: all tests passed")
