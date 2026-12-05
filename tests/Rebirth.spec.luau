--!strict
local Modules = require("./SharedModules")
local B = Modules.BigNum
local C = Modules.Config
local F = Modules.Formulas
local Schema = Modules.ProfileSchema
local Stats = Modules.Stats

local rule = C.Rebirth
assert(B.eq(F.rebirthRequirement(0), B.new(rule.baseRequirement)))
assert(B.eq(F.rebirthRequirement(rule.introCount - 1), B.new(rule.baseRequirement)))
assert(
	B.eq(F.rebirthRequirement(rule.introCount), B.new(rule.baseRequirement + rule.quadraticCost))
)
assert(B.eq(F.rebirthCost(0, rule.introCount), B.new(rule.introCount * rule.baseRequirement)))
assert(B.gt(F.rebirthRequirement(600), F.rebirthRequirement(599)))

local quote = Schema.new(0)
for _, start in { 0, rule.introCount - 1, rule.introCount, rule.lateCostStart - 5 } do
	quote.rebirths = start
	quote.rebirthsLifetime = start
	local total = 0
	for count = 1, 20 do
		total += B.toNumber(F.rebirthRequirement(start + count - 1))
		local cost = F.rebirthCost(start, count)
		assert(math.abs(B.toNumber(cost) - total) < 1e-12 * total)
		quote.currencies.essence = B.sub(cost, B.one())
		assert(F.rebirthCount(quote) == count - 1, `One Essence short at {start} + {count}`)
		quote.currencies.essence = cost
		assert(F.rebirthCount(quote) == count, `Exact threshold at {start} + {count}`)
	end
end

quote.rebirths, quote.rebirthsLifetime = 0, 0
quote.currencies.essence = B.mulNum(F.rebirthRequirement(0), rule.introCount)
assert(F.rebirthCount(quote) == rule.introCount)
quote.currencies.essence = F.rebirthCost(0, 1_000_000)
assert(F.rebirthCount(quote) == 1_000_000)
local rampStart = rule.lateCostStart
assert(B.gt(F.rebirthRequirement(rampStart), F.rebirthRequirement(rampStart - 1)))
quote.rebirths, quote.rebirthsLifetime = rampStart, rampStart
quote.currencies.essence = F.rebirthCost(rampStart, 7)
assert(F.rebirthCount(quote) == 7)
quote.rebirths, quote.rebirthsLifetime = 0, 0
quote.currencies.essence = B.fromParts(1, 405)
local lateCount = F.rebirthCount(quote)
assert(lateCount > rule.lateCostStart and lateCount < 100_000)
assert(B.gte(quote.currencies.essence, F.rebirthCost(0, lateCount)))
assert(B.lt(quote.currencies.essence, F.rebirthCost(0, lateCount + 1)))
quote.rebirthsLifetime = rule.maxCount - 20
assert(F.rebirthCount(quote) == 20)
quote.rebirthsLifetime = rule.maxCount
assert(F.rebirthCount(quote) == 0)
assert(F.ascensionMultiplier(0) == 1)
assert(F.ascensionMultiplier(1) == 1 + rule.ascension.bonusPerAscension)
assert(F.ascensionMultiplier(2) > F.ascensionMultiplier(1))
assert(F.ascensionMultiplier(2) - F.ascensionMultiplier(1) < F.ascensionMultiplier(1) - 1)

local profile = Schema.new(100)
profile.currencies.essence = F.rebirthRequirement(0)
profile.essenceThisAscension = B.new(3e6)
profile.essenceLifetime = B.new(5e6)
profile.counters.utcPlaySeconds = 42
profile.purchases.receipt = 123
profile.equippedTitle = "emberheart"
profile.offlineEssencePending = B.new(100)
for _, currency in C.Currencies do
	if currency.id ~= "essence" then
		profile.currencies[currency.id] = B.new(currency.order)
	end
	for _, policy in { rule, rule.ascension, rule.transcendence } do
		assert(
			(policy.reset.currencies[currency.id] == true)
				~= (table.find(policy.keep.currencies, currency.id) ~= nil),
			currency.id
		)
	end
end
for _, upgrade in C.Upgrades do
	profile.upgrades[upgrade.id] = 1
	for _, policy in { rule, rule.ascension, rule.transcendence } do
		assert(
			(policy.reset.upgradeBoards[upgrade.board] == true)
				~= (table.find(policy.keep.upgradeBoards, upgrade.board) ~= nil),
			upgrade.board
		)
	end
end

local before = (table.clone(profile) :: unknown) :: { [string]: unknown }
local previousPoints = profile.currencies.shards
local rebirthStats = Stats.compute(profile, 100)
F.applyRebirth(profile, rebirthStats.rebirthCount, rebirthStats.rebirthPointGain)
local after = (profile :: unknown) :: { [string]: unknown }
assert(profile.rebirths == 1 and profile.rebirthsLifetime == 1)
for field, value in before do
	if
		field ~= "currencies"
		and field ~= "upgrades"
		and field ~= "rebirths"
		and field ~= "rebirthsLifetime"
	then
		assert(table.find(rule.keep.profileFields, field), `Missing keep policy for {field}`)
		assert(after[field] == value, `Rebirth changed {field}`)
	end
end
assert(B.isZero(profile.currencies.essence))
assert(B.eq(profile.currencies.shards, B.add(previousPoints, rebirthStats.rebirthPointGain)))
for _, id in rule.keep.currencies do
	assert(profile.currencies[id].m > 0, id)
end
for _, upgrade in C.Upgrades do
	local level = profile.upgrades[upgrade.id]
	assert(if rule.reset.upgradeBoards[upgrade.board] then level == nil else level == 1, upgrade.id)
end

local rebirthBalance = profile.currencies.shards
local noActive = table.clone(profile)
noActive.rebirths = 0
assert(B.eq(Stats.compute(profile, 100).essenceValue, Stats.compute(noActive, 100).essenceValue))
assert(B.eq(F.achievementProgress(profile, "rebirths"), B.one()))

local legacy = (Schema.snapshot(profile, 101) :: unknown) :: { [string]: unknown }
legacy.schemaVersion = 6
legacy.rebirths = nil
legacy.rebirthsLifetime = nil
local migrated = assert(Schema.migrate(legacy))
assert(migrated.schemaVersion == Schema.VERSION)
assert(migrated.rebirths == 0 and migrated.rebirthsLifetime == 0)
assert(B.eq(migrated.essenceThisAscension, profile.essenceThisAscension))
assert(migrated.purchases.receipt == profile.purchases.receipt)
assert(migrated.counters.utcPlaySeconds == profile.counters.utcPlaySeconds)

local reloaded = assert(Schema.migrate(Schema.snapshot(profile, 102)))
assert(reloaded.rebirths == 1 and reloaded.rebirthsLifetime == 1)
assert(Schema.clientData(reloaded).rebirthsLifetime == 1)
for _, invalid in { -1, 0.5, math.huge, 0 / 0, 2 } do
	local malformed = table.clone(reloaded)
	malformed.rebirths = invalid
	assert(Schema.migrate(malformed) == nil, "Malformed active Rebirths must fail validation")
end

local version7 = Schema.snapshot(profile, 103)
version7.schemaVersion = 7
version7.currencies.shards = B.new(23.5)
version7.rebirths = 3
version7.rebirthsLifetime = 8
version7.ascensions = 2
version7.zones.twilight_field = true
version7.counters.ascensionsLifetime = 12
version7.counters.ascensionsTracked = 2
local converted = assert(Schema.migrate(version7))
assert(B.eq(version7.currencies.shards, B.new(23.5)))
assert(math.abs(B.toNumber(converted.currencies.shards) - 26.5) < 1e-10)
assert(
	converted.schemaVersion == Schema.VERSION
		and converted.upgrades.asc_essence == profile.upgrades.asc_essence
)
assert(converted.rebirths == 3 and converted.rebirthsLifetime == 8)
assert(converted.ascensions == 2 and converted.zones.twilight_field)
assert(Stats.compute(converted, 100).ascensionMultiplier == F.ascensionMultiplier(12))
assert(B.eq(assert(Schema.migrate(converted)).currencies.shards, converted.currencies.shards))
version7.rebirths = 9
assert(Schema.migrate(version7) == nil)

local result = F.applyAscension(profile, Stats.compute(profile, 100))
assert(result.ascensions == 1 and result.multiplier == F.ascensionMultiplier(1))
assert(profile.rebirths == 0 and profile.rebirthsLifetime == 1)
assert(B.eq(F.achievementProgress(profile, "rebirths"), B.one()))
assert(B.eq(profile.currencies.shards, rebirthBalance))
assert(profile.upgrades.asc_essence == nil and B.isZero(profile.essenceThisAscension))
local lingering = Schema.new(0)
lingering.upgrades.asc_keepspawn = 1
lingering.upgrades.ess_spawn = 2
lingering.upgrades.ess_bulk = 3
lingering.upgrades.ess_value = 4
F.applyAscension(lingering, Stats.compute(lingering, 100))
assert(lingering.upgrades.ess_spawn == 2 and lingering.upgrades.ess_bulk == 3)
assert(lingering.upgrades.ess_value == nil)
lingering.upgrades.tr_keepess = 1
lingering.upgrades.ess_value = 4
F.applyAscension(lingering, Stats.compute(lingering, 100))
assert(lingering.upgrades.ess_value == 4)

profile.ascensions = 2 -- Exercise a pending legacy counter delta before the Transcendence reset.
profile.upgrades.asc_essence = 1
profile.upgrades.ess_spawn = 3
profile.upgrades.en_gain = 2
F.applyTranscendence(profile, B.one())
assert(profile.ascensions == 0 and profile.transcendences == 1)
assert(Stats.compute(profile, 100).ascensionMultiplier == F.ascensionMultiplier(2))
assert(B.eq(profile.currencies.shards, rebirthBalance) and profile.upgrades.asc_essence == 1)
assert(profile.upgrades.ess_spawn == nil and profile.upgrades.en_gain == nil)

print("Rebirth costs, bulk limits and rewards, lifetime Ascension boosts, and migration passed")
