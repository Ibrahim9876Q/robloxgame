--!strict
local Modules = require("./SharedModules")
type Big = { m: number, e: number }
local Types = require("../src/shared/Types")
type Derived = {
	essenceTier: number,
	essenceValue: Big,
	spawnInterval: number,
	spawnAmount: number,
	fieldCapacity: number,
	collectRange: number,
	walkSpeed: number,
	magnetInterval: number?,
	rebirthCount: number,
	rebirthPointGain: Big,
	ascensionMultiplier: number,
	nextAscensionMultiplier: number,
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
local B = Modules.BigNum :: { new: (number) -> Big, toNumber: (Big) -> number }
local S = (Modules.Stats :: unknown) :: { compute: (Types.PlayerData) -> Derived }
local F = Modules.Formulas
local C = Modules.Config :: {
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
	TRANSCEND_ESSENCE_REQUIREMENT: number,
	TRANSCEND_MIN_ASCENSIONS: number,
	TITLE_INDEX_BONUS: number,
	RUNE_INDEX_BONUS: number,
	Upgrades: { { id: string, effect: { stat: string, kind: string, perLevel: number } } },
	EssenceTiers: { { valueMult: number } },
	Runes: { Types.RuneDef },
	Titles: { Types.TitleDef },
	STACKING_LIMITS: { [string]: { knee: number, exponent: number } },
}

local runes: { [string]: Types.RuneDef } = {}
for _, def in C.Runes do
	runes[def.id] = def
end

local function runeBoost(id: string, boost: number, count: number): number
	return F.runeBoost(runes[id], runes[id].boosts[boost], count)
end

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

local data = Modules.ProfileSchema.new(0)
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
assert(base.walkSpeed == C.BASE_WALK_SPEED + 2, "Invalid base walk speed")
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
local titleIndex = 1 + 2 * C.TITLE_INDEX_BONUS
local runeIndex = 1 + 2 * C.RUNE_INDEX_BONUS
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
data.runeAltars.starter = { opened = 5000, seconds = 100 }
data.titles = { emberheart = 1, wanderer = 25 }
data.equippedTitle = "wanderer"
data.bestTitleRank = Modules.Formulas.titleRank("emberheart")
data.ascensions = C.TRANSCEND_MIN_ASCENSIONS
data.currencies.essence = F.rebirthCost(0, 100)
data.essenceThisAscension = B.new(1e28)

local combined = S.compute(data)
local tier = F.essenceTier(data.ascensions)
local tierMultiplier = C.EssenceTiers[tier].valueMult
local titleMultiplier = C.Titles[data.bestTitleRank].essenceMult
local persistentEssence = effects.asc_essence ^ 3
	* effects.en_essence
	* effects.tr_essence
	* tierMultiplier
	* combined.ascensionMultiplier
local essenceMult = effects.ess_value ^ 2
	* persistentEssence
	* runeBoost("dawn", 1, 100)
	* titleMultiplier
	* titleIndex
	* (1 + 7 * C.RUNE_INDEX_BONUS)
assert(
	combined.essenceTier == tier and combined.canAscend and combined.canTranscend,
	"Prestige should be available at both thresholds"
)
close(combined.multipliers.essenceMult, essenceMult)
close(B.toNumber(combined.essenceValue), C.BASE_ESSENCE_VALUE * essenceMult)
close(
	combined.spawnInterval,
	C.BASE_SPAWN_INTERVAL / (effects.ess_spawn ^ 3 * runeBoost("ember", 1, 100))
)
assert(combined.spawnAmount == C.BASE_SPAWN_AMOUNT + 2, "Spawn bulk should include its upgrade")
assert(
	combined.fieldCapacity == C.BASE_FIELD_CAPACITY + 32,
	"Field capacity should include its upgrade"
)
assert(
	combined.collectRange == C.BASE_COLLECT_RANGE + 5,
	"Collect range should include both upgrade boards"
)
assert(combined.walkSpeed == C.BASE_WALK_SPEED + 6, "Walk speed should include its upgrade")
close(
	assert(combined.magnetInterval, "An upgraded magnet should have a pulse interval"),
	C.MAGNET_BASE_INTERVAL - 3 * C.MAGNET_STEP
)
close(
	combined.runeInterval,
	C.BASE_RUNE_INTERVAL
		/ (effects.asc_runespeed ^ 2 * effects.rn_speed ^ 3 * runeBoost("gale", 1, 100))
)
local opening = Modules.Formulas.altarStats(data, "starter", combined)
close(opening.interval, combined.runeInterval / 1.2)
close(opening.luck, combined.runeLuck * 1.15)
assert(opening.bulk == math.floor((combined.runeBulk + 1) * 1.25))
assert(
	combined.runeBulk == C.BASE_RUNE_BULK + 1 + 2 + 2,
	"Global rune bulk should include upgrades and additive rune boosts"
)
close(combined.runeLuck, effects.rn_luck ^ 2 * runeBoost("storm", 1, 100))
close(combined.runeDustMult, effects.rn_dust ^ 2)
close(combined.titleLuck, effects.en_luck * effects.tr_luck ^ 2 * runeBoost("dusk", 1, 100))
close(
	B.toNumber(combined.energyPerSecond),
	C.BASE_ENERGY_PER_SECOND
		* effects.en_gain ^ 2
		* runeBoost("verdant", 1, 100)
		* runeBoost("storm", 2, 100)
)
assert(combined.rebirthCount == 100)
close(combined.ascensionMultiplier, F.ascensionMultiplier(data.ascensions))
close(combined.nextAscensionMultiplier, F.ascensionMultiplier(data.ascensions + 1))
close(
	B.toNumber(combined.rebirthPointGain),
	math.floor(100 * effects.asc_shards * effects.tr_shards * runeBoost("tide", 1, 100))
)
assert(B.toNumber(combined.aetherGain) >= effects.tr_aether)
assert(
	combined.keepSpawnUpgrades and combined.keepEssenceUpgrades and combined.autoAscendUnlocked,
	"Purchased unlocks should be active"
)
assert(
	data.upgrades.ess_value == 2 and data.runes.dawn == 100 and data.equippedTitle == "wanderer",
	"Computing derived stats should preserve the input profile"
)

-- Equipping a weaker title or leaving it unequipped keeps the highest bonus.
data.equippedTitle = nil
close(B.toNumber(S.compute(data).essenceValue), B.toNumber(combined.essenceValue))

data.runes = { gale = 1e12 }
data.upgrades.ess_capacity = 500
data.upgrades.ess_value = -10
local clamped = S.compute(data)
assert(
	clamped.fieldCapacity == C.BASE_FIELD_CAPACITY + 8 * 30,
	"Clamp levels before applying their effects"
)
local rawSpeed = effects.asc_runespeed ^ 2 * effects.rn_speed ^ 3 * runeBoost("gale", 1, 1e12)
close(clamped.runeInterval, C.BASE_RUNE_INTERVAL / rawSpeed)
close(
	B.toNumber(clamped.essenceValue),
	C.BASE_ESSENCE_VALUE
		* persistentEssence
		* titleMultiplier
		* titleIndex
		* (1 + C.RUNE_INDEX_BONUS)
)

data.runeAltars.starter.opened = 18000
local veteran = S.compute(data)
close(B.toNumber(veteran.essenceValue), B.toNumber(clamped.essenceValue) * 1.5)
local stacked = Modules.ProfileSchema.new(0)
stacked.upgrades.ess_value = 45
stacked.upgrades.asc_essence = 20
local raw = effects.ess_value ^ 45 * effects.asc_essence ^ 20
local limit = C.STACKING_LIMITS.essenceMult
local reduced = S.compute(stacked).multipliers.essenceMult
close(reduced, limit.knee * (raw / limit.knee) ^ limit.exponent)
stacked.upgrades.asc_essence = 21
local upgraded = S.compute(stacked).multipliers.essenceMult
assert(upgraded > reduced and upgraded < reduced * effects.asc_essence)

local runeStack, discovered = 1, 0
for _, rune in C.Runes do
	for _, boost in rune.boosts do
		if boost.stat == "essenceMult" then
			stacked.runes[rune.id] = 1e12
			runeStack *= boost.cap
			discovered += 1
		end
	end
end
stacked.upgrades.en_essence = 16
stacked.upgrades.tr_essence = 16
local lateRaw = raw
	* effects.asc_essence
	* effects.en_essence ^ 16
	* effects.tr_essence ^ 16
	* runeStack
	* (1 + discovered * C.RUNE_INDEX_BONUS)
local firstTaper = limit.knee * (lateRaw / limit.knee) ^ limit.exponent
local lateLimit = C.LATE_ESSENCE_STACKING_LIMIT
assert(firstTaper > lateLimit.knee)
close(
	S.compute(stacked).multipliers.essenceMult,
	lateLimit.knee * (firstTaper / lateLimit.knee) ^ lateLimit.exponent
)
print("Stats: all tests passed")
