--!strict
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")
local B = Modules.BigNum
local Schema = Modules.ProfileSchema
local C = Modules.Config

-- A saved v1 profile, including an unknown legacy field and late-game BigNums.
local legacy = {
	schemaVersion = 1,
	currencies = {
		essence = B.fromParts(4.25, 450),
		shards = B.new(23),
		energy = B.new(41),
		runeDust = B.new(77),
		aether = B.new(6),
		legacyCurrency = B.new(9),
	},
	essenceThisAscension = B.fromParts(3.4, 470),
	essenceLifetime = B.fromParts(2.1, 501),
	upgrades = { ess_value = 120, tr_keepess = 1 },
	ascensions = 12,
	transcendences = 3,
	zones = { pale_hollow = true, astral_field = true, aura_shrine = true },
	runes = { dawn = 17654, storm = 12, void = 3, astral = 2, primordial = 1 },
	runesOpenedTotal = 17672,
	titles = { emberheart = 2, starforged = 1, primordial = 0, retired = 31 },
	equippedTitle = "emberheart",
	titleRolls = 265,
	settings = { autoRoll = true, reducedEffects = true, hideOtherAuras = false, autoAscend = true },
	lastOnline = 1700000000,
	playTime = 12111,
	legacyField = { marker = "keep" },
}

local spaceIds = {
	"stardust",
	"moonstone",
	"nebulaGas",
	"cometShards",
	"solarFlux",
	"voidMatter",
	"starlight",
	"quasarCores",
}
local function same(expected: unknown, actual: unknown)
	if type(expected) ~= "table" then
		assert(actual == expected, `Expected {tostring(expected)}, got {tostring(actual)}`)
		return
	end
	assert(type(actual) == "table")
	local result = actual :: { [unknown]: unknown }
	for key, value in expected :: { [unknown]: unknown } do
		same(value, result[key])
	end
end

local migrated = assert(Schema.migrate(legacy), "The actual v1 save shape should migrate")
assert(migrated.schemaVersion == C.SCHEMA_VERSION and legacy.schemaVersion == 1)
assert(migrated.settings.screenShake and migrated.settings.screenShakeIntensity == 1)
assert(next(migrated.runeAltars) == nil)
assert(migrated.bestTitleRank == Modules.Formulas.titleRank("starforged"))
for key, value in legacy :: { [string]: unknown } do
	-- v9 refunds and clears the old per-zone trees, so trees and currencies may differ.
	if key ~= "schemaVersion" and key ~= "trees" and key ~= "currencies" then
		same(value, ((migrated :: unknown) :: { [string]: unknown })[key])
	end
end
assert(migrated.currencies ~= legacy.currencies, "Migration should not write into the raw save")
for _, id in spaceIds do
	assert(((legacy.currencies :: unknown) :: { [string]: unknown })[id] == nil)
	assert(B.isZero(((migrated.currencies :: unknown) :: { [string]: typeof(B.zero()) })[id]), id)
end
assert(migrated.classId == "wanderer" and migrated.classes.wanderer)
assert(
	next(migrated.trees) == nil
		and migrated.counters[Modules.Shop.TOKEN_PLAYTIME_COUNTER] == legacy.playTime
		and next(migrated.classes, "wanderer") == nil
)
assert(migrated.galaxy.stage == 1 and migrated.galaxy.level == 0 and B.isZero(migrated.galaxy.xp))
same(migrated, assert(Schema.migrate(migrated), "A current profile should keep every value"))
local fresh = Schema.new(123)
assert(
	fresh.schemaVersion == C.SCHEMA_VERSION
		and fresh.settings.screenShake
		and fresh.settings.screenShakeIntensity == 1
)
assert(Schema.migrate(fresh), "New profiles should match current schema")

local second = assert(Schema.migrate(legacy))
migrated.trees.gal_core = 3
migrated.classes.celestial = true
migrated.classId = "celestial"
migrated.counters.starsCollected = 25
migrated.galaxy = { stage = 2, level = 3, xp = B.new(15) }
assert(
	next(second.trees) == nil
		and second.classId == "wanderer"
		and second.counters.starsCollected == nil
)

local version2 = (table.clone(migrated) :: unknown) :: { [string]: unknown }
version2.schemaVersion = 2
version2.runeAltars = nil
version2.bestTitleRank = nil
local upgraded = assert(Schema.migrate(version2), "A Phase 8 profile should load")
assert(upgraded.schemaVersion == C.SCHEMA_VERSION and next(upgraded.runeAltars) == nil)
assert(upgraded.bestTitleRank == migrated.bestTitleRank)
for key, value in version2 do
	-- v9 refunds and clears the old per-zone trees, so trees and currencies may differ.
	if key ~= "schemaVersion" and key ~= "trees" and key ~= "currencies" then
		same(value, ((upgraded :: unknown) :: { [string]: unknown })[key])
	end
end

migrated.runeAltars.starter = { opened = 31, seconds = 2.75 }
local saved = Schema.snapshot(migrated, legacy.lastOnline + 1)
assert(saved.lastOnline == legacy.lastOnline + 1 and saved.galaxy.xp ~= migrated.galaxy.xp)
migrated.galaxy.level = 4
migrated.trees.gal_core = 4
migrated.classes.celestial = false
migrated.counters.starsCollected += 1
migrated.runeAltars.starter.opened += 1
assert(saved.galaxy.level == 3 and saved.trees.gal_core == 3)
assert(saved.classes.celestial and saved.counters.starsCollected == 25)
assert(saved.runeAltars.starter.opened == 31 and saved.runeAltars.starter.seconds == 2.75)
same(saved, assert(Schema.migrate(saved), "The snapshot should load with all new progress"))

local future = table.clone(saved)
future.schemaVersion = C.SCHEMA_VERSION + 1
assert(Schema.migrate(future) == nil, "Future saves must never be overwritten")
local malformed = table.clone(legacy)
malformed.currencies = table.clone(legacy.currencies)
malformed.currencies.essence = { m = 0, e = 10 }
assert(Schema.migrate(malformed) == nil, "A corrupt v1 balance must not be replaced with defaults")
local corruptV2 = table.clone(saved)
corruptV2.schemaVersion = 2
corruptV2.galaxy = { stage = 1, level = 0, xp = { m = 0, e = 10 } }
assert(Schema.migrate(corruptV2) == nil, "A corrupt v2 XP value must not be replaced")

type RawProfile = { [string]: unknown }
local function cloneSaved(): RawProfile
	return table.clone((saved :: unknown) :: RawProfile)
end

local paidCounter = assert(Modules.Shop.LuckSurge.paidSecondsCounter)
local luckCounter = Modules.Shop.LuckSurge.counter
local version5 = cloneSaved()
version5.schemaVersion = 5
version5.settings = {
	autoRoll = true,
	reducedEffects = false,
	hideOtherAuras = true,
	autoAscend = true,
	legacyFlag = true,
}
version5.bestTitleRank = 15 -- Primordial Essence, the pre-Phase-13 cap.
version5.runeAltars = { starter = { opened = 300, seconds = 47.5 } }
version5.purchases = { priorReceipt = legacy.lastOnline }
version5.counters = { [paidCounter] = 140, [luckCounter] = saved.lastOnline + 87 }
version5.robuxSpent = 25
version5.tokens = 41
local v6 = assert(Schema.migrate(version5), "Version 5 profiles must keep their progression")
assert(v6.schemaVersion == C.SCHEMA_VERSION)
assert(v6.settings.screenShake and v6.settings.screenShakeIntensity == 1)
same(version5.settings, v6.settings)
same(version5.runeAltars, v6.runeAltars)
same(version5.purchases, v6.purchases)
assert(v6.bestTitleRank == 15 and v6.robuxSpent == 25 and v6.tokens == 41)
assert(v6.counters[paidCounter] == 140 and v6.counters[luckCounter] == saved.lastOnline + 87)
assert((version5.settings :: RawProfile).screenShake == nil and version5.schemaVersion == 5)

v6.settings.screenShake = false
v6.settings.screenShakeIntensity = 0.37
local shakeSave = Schema.snapshot(v6, saved.lastOnline)
v6.settings.screenShake = true
v6.settings.screenShakeIntensity = 0
local rejoined = assert(Schema.migrate(shakeSave))
local replicated = Schema.clientData(rejoined)
assert(not replicated.settings.screenShake and replicated.settings.screenShakeIntensity == 0.37)
shakeSave.settings.screenShakeIntensity = 0
assert(assert(Schema.migrate(shakeSave)).settings.screenShakeIntensity == 0)
local malformedSettings = (shakeSave.settings :: unknown) :: RawProfile
malformedSettings.screenShake = "false"
malformedSettings.screenShakeIntensity = 0 / 0
local repairedShake = assert(Schema.migrate(shakeSave))
assert(repairedShake.settings.screenShake and repairedShake.settings.screenShakeIntensity == 1)

local phase9 = cloneSaved()
phase9.schemaVersion = 3
phase9.tokens, phase9.tokenTick, phase9.purchases = nil, nil, nil
phase9.robuxSpent, phase9.achievements, phase9.pinnedCurrencies = nil, nil, nil
phase9.runeAltars = {
	starter = { opened = 31.75, seconds = 2.5 },
	advanced = { opened = 1 / 0, seconds = -5 },
	prime = { opened = 1500 },
	ancient = { seconds = 2.25 },
	celestial = false,
}
phase9.bestTitleRank = math.huge
local fixed = assert(Schema.migrate(phase9))
assert(fixed.schemaVersion == C.SCHEMA_VERSION and phase9.schemaVersion == 3)
assert(fixed.tokens == 0 and fixed.tokenTick == 0 and fixed.robuxSpent == 0)
assert(
	next(fixed.purchases) == nil
		and next(fixed.achievements) == nil
		and next(fixed.pinnedCurrencies) == nil
)
assert(fixed.bestTitleRank == migrated.bestTitleRank)
same({ opened = 31, seconds = 2.5 }, fixed.runeAltars.starter)
same({ opened = 0, seconds = 0 }, fixed.runeAltars.advanced)
same({ opened = 1500, seconds = 0 }, fixed.runeAltars.prime)
same({ opened = 0, seconds = 2.25 }, fixed.runeAltars.ancient)
assert(fixed.runeAltars.celestial == nil)
phase9.runeAltars = "bad map"
phase9.bestTitleRank = 15
local repairedPhase9 = assert(Schema.migrate(phase9))
assert(next(repairedPhase9.runeAltars) == nil and repairedPhase9.bestTitleRank == 15)

local phase13 = Schema.new(saved.lastOnline)
phase13.titles = { primordial = 3, genesis = 2, the_absolute = 1 }
phase13.equippedTitle = "genesis"
phase13.bestTitleRank = 15
phase13.achievements.firstUltraRareTitle = 1
local phase13Reloaded = assert(Schema.migrate(Schema.snapshot(phase13, saved.lastOnline)))
same(phase13.titles, phase13Reloaded.titles)
assert(phase13Reloaded.equippedTitle == "genesis" and phase13Reloaded.bestTitleRank == 22)
assert(phase13Reloaded.achievements.firstUltraRareTitle == 1)
assert(phase13Reloaded.schemaVersion == C.SCHEMA_VERSION)

local phase10 = cloneSaved()
phase10.schemaVersion = 4
phase10.tokens, phase10.tokenTick, phase10.robuxSpent = 124.9, 1700000010, -99
phase10.purchases =
	{ delivered = true, dated = 1700000000, incomplete = false, broken = "true", [""] = true }
phase10.pinnedCurrencies =
	{ essence = false, stardust = true, energy = -3, retired = true, retiredUnpinned = false }
phase10.achievements =
	{ essenceCollected = 4.7, ascensions = 2000, starsCollected = math.huge, retired = 42 }
phase10.counters = { [luckCounter] = saved.lastOnline + 200 }
local repairedShop =
	assert(Schema.migrate(phase10), "Repair malformed shop entries without rejecting the profile")
assert(
	repairedShop.tokens == 124
		and repairedShop.tokenTick == 1700000010
		and repairedShop.robuxSpent == 0
)
assert(repairedShop.purchases.delivered == 0 and repairedShop.purchases.dated == 1700000000)
assert(repairedShop.purchases.incomplete == nil and repairedShop.purchases.broken == nil)
assert(
	repairedShop.pinnedCurrencies.essence == false
		and repairedShop.pinnedCurrencies.stardust == true
)
assert(repairedShop.pinnedCurrencies.energy == nil and repairedShop.pinnedCurrencies.retired)
assert(repairedShop.pinnedCurrencies.retiredUnpinned == false)
assert(
	repairedShop.achievements.essenceCollected == 4 and repairedShop.achievements.ascensions == 999
)
assert(repairedShop.achievements.starsCollected == nil)
assert(repairedShop.achievements.retired == 42)
assert(repairedShop.counters[luckCounter] == nil and repairedShop.counters[paidCounter] == 200)
local frozenShop = Schema.snapshot(repairedShop, repairedShop.lastOnline)
repairedShop.purchases.newPurchase = 1700000011
repairedShop.achievements.ascensions = 100
repairedShop.pinnedCurrencies.essence = true
assert(frozenShop.purchases.newPurchase == nil and frozenShop.achievements.ascensions == 999)
assert(frozenShop.pinnedCurrencies.essence == false)
same(frozenShop, assert(Schema.migrate(frozenShop)))

phase10.tokens, phase10.tokenTick, phase10.robuxSpent = math.huge, {}, 0 / 0
phase10.purchases, phase10.achievements, phase10.pinnedCurrencies = false, 15, "invalid"
local resetShop = assert(Schema.migrate(phase10))
assert(resetShop.tokens == 0 and resetShop.tokenTick == 0 and resetShop.robuxSpent == 0)
assert(
	next(resetShop.purchases) == nil
		and next(resetShop.achievements) == nil
		and next(resetShop.pinnedCurrencies) == nil
)

local outgrown = cloneSaved()
outgrown.galaxy = { stage = 2, level = 999, xp = B.new(15) }
local repaired = assert(Schema.migrate(outgrown))
assert(repaired.galaxy.stage == 2 and repaired.galaxy.level == C.Space.GALAXY_STAGES[2].maxLevel)
assert(B.eq(repaired.galaxy.xp, saved.galaxy.xp), "Level repair must preserve XP")
assert((outgrown.galaxy :: Types.GalaxyState).level == 999, "Repair must leave the input alone")
outgrown.galaxy = { stage = 999, level = 999, xp = B.new(15) }
local finalStage = #C.Space.GALAXY_STAGES
local clamped = assert(Schema.migrate(outgrown))
assert(
	clamped.galaxy.stage == finalStage
		and clamped.galaxy.level == C.Space.GALAXY_STAGES[finalStage].maxLevel
)
outgrown.galaxy = { stage = -9, level = -8 }
local lower = assert(Schema.migrate(outgrown))
assert(lower.galaxy.stage == 1 and lower.galaxy.level == 0 and B.isZero(lower.galaxy.xp))
outgrown.galaxy = { stage = 2.8, level = 1.5 }
local fractional = assert(Schema.migrate(outgrown))
assert(fractional.galaxy.stage == 2 and fractional.galaxy.level == 1)
outgrown.galaxy = { stage = "second", level = 0 }
assert(Schema.migrate(outgrown) == nil, "Nonnumeric galaxy progress is structurally invalid")

local removedClass = cloneSaved()
removedClass.classId = "retired"
removedClass.classes = { wanderer = false, celestial = true, retired = true }
local roster = assert(Schema.migrate(removedClass))
assert(
	roster.classId == "wanderer"
		and roster.classes.wanderer
		and roster.classes.celestial
		and roster.classes.retired
)
assert(
	(removedClass.classes :: RawProfile).wanderer == false,
	"Class repair must leave the input alone"
)
removedClass.classId = "celestial"
assert(assert(Schema.migrate(removedClass)).classId == "celestial", "Keep a valid selected class")
removedClass.classId = "demon"
assert(
	assert(Schema.migrate(removedClass)).classId == "wanderer",
	"A locked class cannot stay selected"
)
removedClass.classes = { wanderer = "old marker", celestial = true }
assert(assert(Schema.migrate(removedClass)).classes.wanderer, "Always repair the starter class")

local sparse = cloneSaved()
sparse.currencies = { essence = saved.currencies["essence"], legacyCurrency = B.new(1) }
sparse.trees = nil
sparse.counters = nil
local supplemented = assert(Schema.migrate(sparse))
assert(
	next(supplemented.trees) == nil
		and supplemented.counters[Modules.Shop.TOKEN_PLAYTIME_COUNTER] == supplemented.playTime
)
local essence: Types.CurrencyId = "essence"
for _, def in C.Currencies do
	if def.id == essence then
		assert(B.eq(supplemented.currencies[def.id], saved.currencies[def.id]))
	else
		assert(B.isZero(supplemented.currencies[def.id]), def.id)
	end
end
same(
	(sparse.currencies :: RawProfile).legacyCurrency,
	((supplemented.currencies :: unknown) :: RawProfile).legacyCurrency
)
sparse.currencies = nil
sparse.galaxy = nil
sparse.classes = nil
local missing = assert(Schema.migrate(sparse))
assert(
	B.isZero(missing.currencies[essence]) and missing.galaxy.stage == 1 and missing.classes.wanderer
)
sparse.counters = "lost map"
assert(Schema.migrate(sparse) == nil, "Malformed counters must not be silently discarded")
sparse.counters = nil
sparse.trees = { gal_core = "lost level" }
assert(Schema.migrate(sparse) == nil, "Malformed trees must not be silently discarded")

local counters = cloneSaved()
local key = Modules.Formulas.voidFeedCounter(essence)
counters.counters = { starsCollected = 19, [key] = 4.321 }
local fed = assert(Schema.migrate(counters))
local reloaded = assert(Schema.migrate(Schema.snapshot(fed, saved.lastOnline)))
assert(reloaded.counters.starsCollected == 19 and reloaded.counters[key] == 4.321)
counters.counters = { starsCollected = 4.321 }
assert(Schema.migrate(counters) == nil, "Activity counts still require integers")
counters.counters = { [key] = math.huge }
assert(Schema.migrate(counters) == nil, "Void history must be finite")
print("ProfileSchema: migration, repairs, and snapshots passed")
