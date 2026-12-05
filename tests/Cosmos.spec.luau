--!strict
local roblox = require("@lune/roblox")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

local B, C, F = Modules.BigNum, Modules.Config, Modules.Formulas
local Stats, Purchase = Modules.Stats, Modules.TreePurchase
local ESSENCE: Types.CurrencyId = "essence"
local STARDUST: Types.CurrencyId = "stardust"
local data = Modules.ProfileSchema.new(0)

local function close(actual: number, expected: number)
	assert(
		math.abs(actual - expected) <= 1e-10 * math.max(1, math.abs(expected)),
		`Expected {expected}, got {actual}`
	)
end

local function progress(req: Types.UnlockRequirement, amount: number, met: boolean)
	local current, target, unlocked = F.requirementProgress(data, req)
	close(current, amount)
	assert(target == req.amount and unlocked == met, req.kind)
end

progress({ kind = "free", amount = 0, label = "" }, 0, true)
progress({ kind = "ascensions", amount = 2, label = "" }, 0, false)
data.ascensions = 2
progress({ kind = "ascensions", amount = 2, label = "" }, 2, true)
data.transcendences = 3
progress({ kind = "transcendences", amount = 3, label = "" }, 3, true)
data.essenceLifetime = B.new(499)
progress({ kind = "lifetimeEssence", amount = 500, label = "" }, 499, false)
data.essenceLifetime = B.new(500)
progress({ kind = "lifetimeEssence", amount = 500, label = "" }, 500, true)
data.essenceLifetime = B.fromParts(3, 500)
local huge, _, met =
	F.requirementProgress(data, { kind = "lifetimeEssence", amount = 500, label = "" })
assert(huge < math.huge and met, "BigNum thresholds must stay displayable and comparable")
data.galaxy = { stage = 3, level = 5, xp = B.zero() }
progress({ kind = "galaxyLevel", amount = 30, label = "" }, 30, true)
data.trees = { first = 4, second = 1, zero = 0 }
progress({ kind = "treeNodes", amount = 3, label = "" }, 2, false)

for stage, def in C.Space.GALAXY_STAGES do
	close(B.toNumber(F.galaxyLevelXp(stage, 0)), def.xpBase)
	close(
		B.toNumber(F.galaxyLevelXp(stage, def.maxLevel - 1)),
		def.xpBase * def.xpGrowth ^ (def.maxLevel - 1)
	)
end
assert(B.isZero(F.voidGain(B.zero(), 2)))
close(B.toNumber(F.voidGain(B.new(99), 2)), 2 ^ C.Space.VOID_EXPONENT * 2)
close(B.toNumber(F.voidGain(B.fromParts(1, 450), 1)), 450 ^ C.Space.VOID_EXPONENT)
local function checkVoidSplit(amount: Types.BigNum, previousLog: number?)
	local multiplier = 3.25
	local single, singleLog = F.voidGain(amount, multiplier, previousLog)
	local split, splitLog = B.zero(), previousLog
	local remaining = amount
	for _ = 1, 10 do
		local offered = B.mulNum(remaining, 0.1)
		local earned
		earned, splitLog = F.voidGain(offered, multiplier, splitLog)
		split = B.add(split, earned)
		remaining = B.sub(remaining, offered)
	end
	local last, finalLog = F.voidGain(remaining, multiplier, splitLog)
	local ratio = B.toNumber(B.div(B.add(split, last), single))
	close(ratio, 1)
	close(finalLog, singleLog)
end
checkVoidSplit(B.new(10000))
checkVoidSplit(B.fromParts(1, 450))
checkVoidSplit(B.fromParts(9, 448), 449.5)
checkVoidSplit(B.new(0.00000002), 0.031)
local reward, history = F.voidGain(B.new(100), 1)
local nextReward, nextHistory = F.voidGain(B.new(100), 1, history)
assert(B.lt(nextReward, reward) and nextHistory > history)
assert(
	F.voidFeedCounter(ESSENCE) ~= F.voidFeedCounter(STARDUST),
	"Feed histories must be per currency"
)
close(F.auraPower(B.new(99), 0.1), 2 / C.Space.AURA_POWER_LOG_CAP + 0.1)
assert(F.auraPower(B.fromParts(1, 450), 0.1) == 1 and F.auraPower(B.zero(), 0) == 0)

local purchaseNode: Types.TreeNodeDef = {
	id = "test",
	tree = "galaxy",
	grid = roblox.Vector2.zero,
	name = "Test",
	description = "",
	requires = { "first", "second" },
	effect = { stat = "stardustMult", kind = "mult", perLevel = 2 },
	costs = {
		{ currency = ESSENCE, base = 10, growth = 2 },
		{ currency = ESSENCE, base = 5, growth = 2 },
		{ currency = STARDUST, base = 8, growth = 1 },
	},
	maxLevel = 4,
	galaxyStage = 3,
}
data.currencies[ESSENCE] = B.new(100)
data.currencies[STARDUST] = B.new(16)
assert(Purchase.plan(data, purchaseNode, "max") == 0, "The tree's zone must be unlocked")
data.zones.starfall_isle = true
data.galaxy.stage = 2
assert(Purchase.plan(data, purchaseNode, "max") == 0, "The galaxy stage must be reached")
data.galaxy.stage = 3
data.trees = {}
assert(Purchase.plan(data, purchaseNode, "max") == 0, "A child needs an owned parent")
data.trees.second = 1
local first, price = Purchase.plan(data, purchaseNode, "one")
assert(first == 1 and B.eq(price.essence, B.new(15)) and B.eq(price.stardust, B.new(8)))
local levels, costs = Purchase.plan(data, purchaseNode, "max")
assert(levels == 2 and B.eq(costs.essence, B.new(45)) and B.eq(costs.stardust, B.new(16)))
assert(B.eq(data.currencies[ESSENCE], B.new(100)) and data.trees.test == nil)
data.currencies[ESSENCE] = B.new(14)
local bought, empty = Purchase.plan(data, purchaseNode, "one")
assert(bought == 0 and next(empty) == nil, "An unaffordable currency must cancel the whole level")

local nodes: { [string]: Types.TreeNodeDef } = {}
local counts: { [string]: number } = {}
local grid: { [string]: boolean } = {}
for _, def in C.Trees do
	assert(nodes[def.id] == nil and #def.costs > 0, def.id)
	nodes[def.id] = def
	counts[def.tree] = (counts[def.tree] or 0) + 1
	local pos = def.grid
	local cell = `{def.tree}/{pos.X}/{pos.Y}`
	assert(not grid[cell] and pos.X >= -3 and pos.X <= 3 and pos.Y >= 0 and pos.Y <= 6, cell)
	grid[cell] = true
	for _, id in def.requires do
		local parent = nodes[id]
		assert(parent and parent.tree == def.tree and parent.grid.Y < pos.Y, def.id)
		assert((parent.galaxyStage or 1) <= (def.galaxyStage or 1), id)
	end
	if def.tree == "galaxy" then
		assert(def.galaxyStage and def.galaxyStage >= 1 and def.galaxyStage <= 5, def.id)
		assert(def.costs[1].currency == ESSENCE and def.costs[2].currency == STARDUST, def.id)
	end
end
local treeCount = 0
for _, count in counts do
	assert(count >= 12 and count <= 20)
	treeCount += 1
end
assert(treeCount == 7)

local baseData = Modules.ProfileSchema.new(0)
for _, node in C.Trees do
	local initial = Stats.compute(baseData).multipliers[node.effect.stat]
	baseData.trees[node.id] = 2
	local boosted = Stats.compute(baseData).multipliers[node.effect.stat]
	baseData.trees[node.id] = nil
	local owned = math.min(2, node.maxLevel)
	local effect = node.effect
	local expected = if effect.kind == "mult"
		then initial * effect.perLevel ^ owned
		elseif effect.kind == "add" then initial + effect.perLevel * owned
		else 1
	close(boosted, expected)
end

baseData.classId = "celestial"
baseData.classes.celestial = true
baseData.galaxy = { stage = 4, level = 1, xp = B.zero() }
baseData.trees.gal_heart = 1
baseData.trees.gal_core = 2
baseData.trees.neb_glow = 1
baseData.currencies[ESSENCE] = B.new(99)
local stats = Stats.compute(baseData)
close(B.toNumber(stats.space.stardustValue), C.Space.BASE_STARDUST_VALUE * 1.5)
close(
	B.toNumber(stats.space.quasarPerEvolve),
	C.Space.GALAXY_STAGES[4].quasar * nodes.gal_heart.effect.perLevel
)
close(stats.auraPower, 2 / C.Space.AURA_POWER_LOG_CAP + 0.02)
close(
	stats.multipliers[nodes.gal_core.effect.stat],
	nodes.gal_core.effect.perLevel ^ 2 * (1 + 46 * C.Space.GALAXY_ESSENCE_BONUS_PER_LEVEL)
)
print("Cosmos: milestones, stats, tree catalog and bulk pricing passed")
