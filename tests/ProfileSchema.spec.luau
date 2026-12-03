--!strict
local Modules = require("./SharedModules")
local B = Modules.BigNum
local Schema = Modules.ProfileSchema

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
	runes = { dawn = 17654, storm = 12 },
	runesOpenedTotal = 17666,
	titles = { emberheart = 2 },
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
assert(migrated.schemaVersion == 2 and legacy.schemaVersion == 1)
for key, value in legacy :: { [string]: unknown } do
	if key ~= "schemaVersion" then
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
		and next(migrated.counters) == nil
		and next(migrated.classes, "wanderer") == nil
)
assert(migrated.galaxy.stage == 1 and migrated.galaxy.level == 0 and B.isZero(migrated.galaxy.xp))
assert(Schema.migrate(migrated) == migrated, "A current profile should pass without remigration")
assert(Schema.migrate(Schema.new(123)), "New profiles should match current schema")

local second = assert(Schema.migrate(legacy))
migrated.trees.gal_core = 3
migrated.classes.celestial = true
migrated.classId = "celestial"
migrated.counters.starsCollected = 25
migrated.galaxy = { stage = 2, level = 3, xp = B.new(15) }
assert(next(second.trees) == nil and second.classId == "wanderer" and next(second.counters) == nil)

local saved = Schema.snapshot(migrated, legacy.lastOnline + 1)
assert(saved.lastOnline == legacy.lastOnline + 1 and saved.galaxy.xp ~= migrated.galaxy.xp)
migrated.galaxy.level = 4
migrated.trees.gal_core = 4
migrated.classes.celestial = false
migrated.counters.starsCollected += 1
assert(saved.galaxy.level == 3 and saved.trees.gal_core == 3)
assert(saved.classes.celestial and saved.counters.starsCollected == 25)
assert(Schema.migrate(saved), "The snapshot should load with all new progress")

local future = table.clone(saved)
future.schemaVersion = 3
assert(Schema.migrate(future) == nil, "Future saves must never be overwritten")
local malformed = table.clone(legacy)
malformed.currencies = table.clone(legacy.currencies)
malformed.currencies.essence = { m = 0, e = 10 }
assert(Schema.migrate(malformed) == nil, "A corrupt v1 balance must not be replaced with defaults")
local corruptV2 = table.clone(saved)
corruptV2.galaxy = { stage = 1, level = 0, xp = { m = 0, e = 10 } }
assert(Schema.migrate(corruptV2) == nil, "A corrupt v2 XP value must not be replaced")
print("ProfileSchema: migration and snapshots passed")
