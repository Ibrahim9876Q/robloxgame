--!strict
local Modules = require("./SharedModules")
local B = Modules.BigNum
local C = Modules.Config
local F = Modules.Formulas
local Schema = Modules.ProfileSchema
local Stats = Modules.Stats

local rule = C.Rebirth
assert(B.eq(F.rebirthRequirement(0), B.new(rule.baseRequirement)))
assert(B.eq(F.rebirthRequirement(1), B.new(rule.baseRequirement * rule.requirementGrowth)))
assert(B.lte(B.mulNum(F.rebirthRequirement(0), 100), F.ascendRequirement(0)))
assert(B.gt(F.rebirthRequirement(600), F.rebirthRequirement(599)))
assert(F.rebirthRequirement(600).e > 308)
assert(F.rebirthMultiplier(0) == 1)
assert(F.rebirthMultiplier(1) == 1 + rule.bonusPerRebirth)
assert(F.rebirthMultiplier(2) == 1 + 2 * rule.bonusPerRebirth)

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
	assert(
		(rule.reset.currencies[currency.id] == true)
			~= (table.find(rule.keep.currencies, currency.id) ~= nil),
		currency.id
	)
end
for _, upgrade in C.Upgrades do
	profile.upgrades[upgrade.id] = 1
	assert(
		(rule.reset.upgradeBoards[upgrade.board] == true)
			~= (table.find(rule.keep.upgradeBoards, upgrade.board) ~= nil),
		upgrade.board
	)
end

local before = (table.clone(profile) :: unknown) :: { [string]: unknown }
F.applyRebirth(profile)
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
for _, id in rule.keep.currencies do
	assert(profile.currencies[id].m > 0, id)
end
for _, upgrade in C.Upgrades do
	local level = profile.upgrades[upgrade.id]
	assert(if rule.reset.upgradeBoards[upgrade.board] then level == nil else level == 1, upgrade.id)
end

local withoutRebirth = table.clone(profile)
withoutRebirth.rebirths = 0
local withBoost = Stats.compute(profile, 100)
local withoutBoost = Stats.compute(withoutRebirth, 100)
local ratio = B.toNumber(B.div(withBoost.essenceValue, withoutBoost.essenceValue))
assert(math.abs(ratio - F.rebirthMultiplier(1)) < 1e-10)
assert(B.eq(F.achievementProgress(profile, "rebirths"), B.one()))

local legacy = (Schema.snapshot(profile, 101) :: unknown) :: { [string]: unknown }
legacy.schemaVersion = 6
legacy.rebirths = nil
legacy.rebirthsLifetime = nil
local migrated = assert(Schema.migrate(legacy))
assert(migrated.schemaVersion == C.SCHEMA_VERSION)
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
F.applyShopAscension(profile, withBoost)
assert(profile.rebirths == 0 and profile.rebirthsLifetime == 1)
assert(B.eq(F.achievementProgress(profile, "rebirths"), B.one()))

print("Rebirth requirements, multiplier, reset policy, achievements, and profile migration passed")
