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

-- A loaded chunk is a dynamic boundary. Describe the test surface explicitly.
type Big = { m: number, e: number }
type Upgrade = { id: string, baseCost: number, costGrowth: number, maxLevel: number }
type Roll = { id: string, chance: number }
type TestRng = { NextNumber: (TestRng) -> number }
type Profile = { ascensions: number, essenceThisAscension: Big, zones: { [string]: boolean } }
type OfflineStats = {
	essenceValue: Big,
	spawnInterval: number,
	spawnAmount: number,
	fieldCapacity: number,
}

local B = bigNum :: {
	new: (number) -> Big,
	fromParts: (number, number) -> Big,
	toNumber: (Big) -> number,
	log10: (Big) -> number,
	eq: (Big, Big) -> boolean,
	lt: (Big, Big) -> boolean,
	gte: (Big, Big) -> boolean,
	add: (Big, Big) -> Big,
	mulNum: (Big, number) -> Big,
}
local F = formulas :: {
	upgradeCost: (Upgrade, number) -> Big,
	maxAffordable: (Upgrade, number, Big) -> (number, Big),
	shardGain: (Profile, number?) -> Big,
	aetherGain: (Profile, number?) -> Big,
	essenceTier: (number) -> number,
	runeBoost: ({ stat: string, perStack: number }, number) -> number,
	rollRune: (number, TestRng) -> string,
	rollTitle: (number, TestRng) -> string,
	offlineEarnings: (Profile, OfflineStats, number) -> Big,
}
local C = config :: {
	Upgrades: { Upgrade },
	Runes: { Roll },
	Titles: { Roll },
	EssenceTiers: { { index: number, ascensionsRequired: number } },
	ASCEND_REQUIREMENT: number,
	ASCEND_SHARD_DIVISOR: number,
	ASCEND_SHARD_EXPONENT: number,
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

local data: Profile =
	{ ascensions = 0, essenceThisAscension = B.new(0), zones = { pale_hollow = true } }
close(F.shardGain(data), B.new(0))
data.essenceThisAscension = B.new(C.ASCEND_REQUIREMENT)
local thresholdShards =
	math.floor((C.ASCEND_REQUIREMENT / C.ASCEND_SHARD_DIVISOR) ^ C.ASCEND_SHARD_EXPONENT)
close(F.shardGain(data, 2.5), B.new(thresholdShards * 2.5))
data.essenceThisAscension = B.fromParts(1, 405)
local hugeShardLog = (405 - math.log10(C.ASCEND_SHARD_DIVISOR)) * C.ASCEND_SHARD_EXPONENT
assert(
	math.abs(B.log10(F.shardGain(data)) - hugeShardLog) < 1e-10,
	"Shard rewards should support Essence past 1e308"
)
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
assert(
	F.runeBoost({ stat = "runeBulk", perStack = 0.25 }, 35) == 1,
	"Rune bulk should floor the bonus"
)
assert(
	F.runeBoost({ stat = "collectRange", perStack = 0.25 }, 64) == 2,
	"Collect range should gain an additive bonus"
)
assert(
	F.runeBoost({ stat = "essenceMult", perStack = 0.25 }, 64) == 3,
	"Essence multiplier should include its base of one"
)
assert(
	F.runeBoost({ stat = "essenceMult", perStack = 0.25 }, 0) == 1,
	"Unowned runes should leave multipliers unchanged"
)

local function rng(values: { number }): TestRng
	local index = 0
	return {
		NextNumber = function()
			index += 1
			return values[index] or 0.9999999999
		end,
	}
end
local function checkRolls(list: { Roll }, roll: (number, TestRng) -> string)
	local rarest, nextRare = list[#list], list[#list - 1]
	assert(roll(1, rng({ 0 })) == rarest.id, "First successful roll should be the rarest")
	assert(
		roll(1, rng({ 1 / rarest.chance, 0 })) == nextRare.id,
		"A miss should roll the next rarity"
	)
	assert(
		roll(2, rng({ 1.5 / rarest.chance })) == rarest.id,
		"Luck should multiply the hit probability"
	)
	assert(roll(1, rng({})) == list[1].id, "A roll with no hits should give the commonest result")
	assert(
		roll(rarest.chance, rng({ 1 })) == rarest.id,
		"A probability of one should guarantee the rarest result"
	)
end
checkRolls(C.Runes, F.rollRune)
checkRolls(C.Titles, F.rollTitle)

local stats = { essenceValue = B.new(4), spawnInterval = 2, spawnAmount = 3, fieldCapacity = 2 }
close(F.offlineEarnings(data, stats, -60), B.new(0))
close(F.offlineEarnings(data, stats, 60), B.new(60))
data.zones.twilight_field = true
close(F.offlineEarnings(data, stats, 60), B.new(1500))
data.zones.astral_field = true
local capped = F.offlineEarnings(data, stats, C.OFFLINE_CAP_SECONDS)
close(capped, B.new(C.OFFLINE_CAP_SECONDS * 1e4))
assert(
	B.eq(capped, F.offlineEarnings(data, stats, 1e9)),
	"Offline awards should stop growing at the cap"
)
print("Formulas: all tests passed")
