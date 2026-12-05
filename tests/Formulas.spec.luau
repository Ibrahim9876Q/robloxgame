--!strict
local Modules = require("./SharedModules")
-- A loaded chunk is a dynamic boundary. Describe the test surface explicitly.
type Big = { m: number, e: number }
type Upgrade = { id: string, baseCost: number, costGrowth: number, maxLevel: number }
type Profile = {
	ascensions: number,
	transcendences: number,
	essenceThisAscension: Big,
	zones: { [string]: boolean },
}
type OfflineStats = {
	essenceValue: Big,
	spawnInterval: number,
	spawnAmount: number,
	fieldCapacity: number,
}

local B = (Modules.BigNum :: unknown) :: {
	new: (number) -> Big,
	fromParts: (number, number) -> Big,
	toNumber: (Big) -> number,
	log10: (Big) -> number,
	eq: (Big, Big) -> boolean,
	lt: (Big, Big) -> boolean,
	gte: (Big, Big) -> boolean,
	gt: (Big, Big) -> boolean,
	isZero: (Big) -> boolean,
	one: () -> Big,
	add: (Big, Big) -> Big,
	mulNum: (Big, number) -> Big,
}
local F = (Modules.Formulas :: unknown) :: {
	upgradeCost: (Upgrade, number) -> Big,
	maxAffordable: (Upgrade, number, Big) -> (number, Big),
	aetherGain: (Profile, number?) -> Big,
	essenceTier: (number) -> number,
	ascendRequirement: (number, number?) -> Big,
	transcendRequirement: (number) -> Big,
	offlineEarnings: (Profile, OfflineStats, number) -> Big,
}
local C = (Modules.Config :: unknown) :: {
	Upgrades: { Upgrade },
	EssenceTiers: { { index: number, ascensionsRequired: number } },
	ASCEND_REQUIREMENT: number,
	TRANSCEND_ESSENCE_REQUIREMENT: number,
	TRANSCEND_MIN_ASCENSIONS: number,
	OFFLINE_CAP_SECONDS: number,
}
local function close(actual: Big, expected: Big)
	assert(
		actual.e == expected.e and math.abs(actual.m - expected.m) < 1e-11,
		`Expected {expected.m}e{expected.e}, got {actual.m}e{actual.e}`
	)
end
local function expectBulk(
	def: Upgrade,
	owned: number,
	budget: Big,
	expectedLevels: number,
	expectedCost: Big
)
	local levels, cost = F.maxAffordable(def, owned, budget)
	assert(
		levels == expectedLevels,
		`{def.id}: expected {expectedLevels} affordable levels, got {levels}`
	)
	close(cost, expectedCost)
	assert(B.gte(budget, cost) or levels == 0, `Bulk price for {def.id} exceeded the budget`)
end

local geometric = { id = "geometric", baseCost = 10, costGrowth = 2, maxLevel = 6 }
close(F.upgradeCost(geometric, 3), B.new(80))
expectBulk(geometric, 0, B.new(9), 0, B.new(0))
expectBulk(geometric, 1, B.new(139), 2, B.new(60))
expectBulk(geometric, 1, B.new(140), 3, B.new(140))
expectBulk(geometric, 5, B.new(1e9), 1, B.new(320))
expectBulk(geometric, 6, B.new(1e9), 0, B.new(0))

local flat = { id = "flat", baseCost = 50, costGrowth = 1, maxLevel = 7 }
expectBulk(flat, 2, B.new(149), 2, B.new(100))
expectBulk(flat, 2, B.new(150), 3, B.new(150))
expectBulk(flat, 2, B.new(1e9), 5, B.new(250))
expectBulk(flat, 2, B.new(-1), 0, B.new(0))
expectBulk({ id = "free", baseCost = 0, costGrowth = 2, maxLevel = 7 }, 2, B.new(0), 5, B.new(0))
local nearFlat = { id = "near-flat", baseCost = 1, costGrowth = 1 + 1e-12, maxLevel = 1000 }
local nearLevels, nearCost = F.maxAffordable(nearFlat, 0, B.new(500))
assert(
	nearLevels == 499 and math.abs(B.toNumber(nearCost) - 499) < 1e-6,
	"Nearly flat price lost precision"
)

local enormous = { id = "enormous", baseCost = 1, costGrowth = 10, maxLevel = 1200 }
close(F.upgradeCost(enormous, 420), B.fromParts(1, 420))
expectBulk(enormous, 420, B.fromParts(1, 430), 10, B.fromParts(1.111111111, 429))
expectBulk(enormous, 1199, B.fromParts(1, 1200), 1, B.fromParts(1, 1199))

-- Compare the closed form against iterative addition on both sides of every catalog boundary.
for _, def in C.Upgrades do
	local lastLevel = def.maxLevel - 1
	local lastCost = F.upgradeCost(def, lastLevel)
	assert(
		lastCost.m >= 1 and lastCost.m < 10 and math.abs(lastCost.e) < math.huge,
		`{def.id} has a non-finite or invalid max-level price`
	)
	expectBulk(def, lastLevel, lastCost, 1, lastCost)
	expectBulk(def, lastLevel, B.mulNum(lastCost, 0.9999999), 0, B.new(0))
	expectBulk(def, def.maxLevel, B.fromParts(1, 500), 0, B.new(0))

	local owned = math.floor(def.maxLevel / 3)
	local sum = B.new(0)
	for levels = 1, def.maxLevel - owned do
		sum = B.add(sum, F.upgradeCost(def, owned + levels - 1))
		for _, direction in { -1, 1 } do
			local budget = B.mulNum(sum, 1 + direction * 1e-10)
			local expected = if direction < 0 then levels - 1 else levels
			local actual, cost = F.maxAffordable(def, owned, budget)
			assert(
				actual == expected,
				`{def.id} boundary at {owned + levels}: expected {expected}, got {actual}`
			)
			assert(not B.lt(budget, cost), `{def.id} returned a bulk price above the budget`)
		end
	end
end

local data: Profile = {
	ascensions = 0,
	transcendences = 0,
	essenceThisAscension = B.new(0),
	zones = { pale_hollow = true },
}
data.essenceThisAscension = B.fromParts(1, 405)
close(F.aetherGain(data), B.new(0))
data.ascensions = C.TRANSCEND_MIN_ASCENSIONS
data.essenceThisAscension = B.new(C.TRANSCEND_ESSENCE_REQUIREMENT * 0.99)
close(F.aetherGain(data), B.new(0))
data.essenceThisAscension = B.new(C.TRANSCEND_ESSENCE_REQUIREMENT)
close(F.aetherGain(data, 1.5), B.new(1.5))
data.essenceThisAscension = B.mulNum(data.essenceThisAscension, 10)
close(F.aetherGain(data), B.new(2))
data.essenceThisAscension = B.fromParts(1, 400)
close(F.aetherGain(data), B.new(math.floor(401 - math.log10(C.TRANSCEND_ESSENCE_REQUIREMENT))))

for i, tier in C.EssenceTiers do
	assert(
		F.essenceTier(tier.ascensionsRequired) == tier.index,
		`Tier {tier.index} should unlock at its threshold`
	)
	if i > 1 then
		assert(
			F.essenceTier(tier.ascensionsRequired - 1) == C.EssenceTiers[i - 1].index,
			`Tier {tier.index} unlocked early`
		)
	end
end
close(F.ascendRequirement(0), B.new(C.ASCEND_REQUIREMENT))
local lastCost = F.ascendRequirement(0)
local lastTailRatio = 0
for ascensions = 1, 40 do
	local cost = F.ascendRequirement(ascensions)
	assert(B.gt(cost, lastCost), `Ascension {ascensions + 1} should cost more`)
	if ascensions >= C.TRANSCEND_MIN_ASCENSIONS then
		local tailRatio = B.log10(cost) - B.log10(lastCost)
		assert(tailRatio > lastTailRatio, `Endgame growth slowed at {ascensions}`)
		lastTailRatio = tailRatio
	end
	assert(B.gt(F.ascendRequirement(ascensions, 1), F.ascendRequirement(ascensions - 1, 1)))
	assert(B.gt(F.ascendRequirement(ascensions, 2), F.ascendRequirement(ascensions, 1)))
	lastCost = cost
end
assert(B.log10(F.ascendRequirement(200)) > 308)
assert(B.lt(F.ascendRequirement(0), F.ascendRequirement(0, 1)))

for era = 1, 5 do
	local requirement = F.transcendRequirement(era)
	assert(B.gt(requirement, F.transcendRequirement(era - 1)))
	if era > 1 then
		close(requirement, B.mulNum(F.transcendRequirement(era - 1), C.PRESTIGE_ERA_GROWTH))
	end
	data.transcendences = era
	data.essenceThisAscension = B.mulNum(requirement, 0.99)
	assert(B.isZero(F.aetherGain(data)))
	data.essenceThisAscension = requirement
	close(F.aetherGain(data), B.one())
end

local stats = { essenceValue = B.new(4), spawnInterval = 2, spawnAmount = 3, fieldCapacity = 2 }
close(F.offlineEarnings(data, stats, -60), B.new(0))
close(F.offlineEarnings(data, stats, 60), B.new(60))
data.zones.twilight_field = true
close(F.offlineEarnings(data, stats, 60), B.new(300))
data.zones.astral_field = true
local capped = F.offlineEarnings(data, stats, C.OFFLINE_CAP_SECONDS)
close(capped, B.new(C.OFFLINE_CAP_SECONDS * 35))
assert(
	B.eq(capped, F.offlineEarnings(data, stats, 1e9)),
	"Offline awards should stop growing at the cap"
)
print("Formulas: all tests passed")
