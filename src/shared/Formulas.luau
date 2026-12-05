--!strict
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Achievements = require(script.Parent.Config.Achievements)
local Shop = require(script.Parent.Config.Shop)
local Progression = require(script.Parent.ProgressionFormulas)
local RuneFormulas = require(script.Parent.RuneFormulas)
local Stats = require(script.Parent.Stats)
local TitleRanks = require(script.Parent.TitleRanks)
local Types = require(script.Parent.Types)

local Formulas = {
	ascendRequirement = Progression.ascendRequirement,
	rebirthMultiplier = Progression.rebirthMultiplier,
	applyRebirth = Progression.applyRebirth,
	shardGain = Progression.shardGain,
	aetherGain = Progression.aetherGain,
	essenceTier = Progression.essenceTier,
	galaxyTotalLevel = Progression.galaxyTotalLevel,
	auraPower = Progression.auraPower,
	runeBoost = RuneFormulas.runeBoost,
	runeBoostCapped = RuneFormulas.runeBoostCapped,
	rollRune = RuneFormulas.rollRune,
	runeUnlocked = RuneFormulas.runeUnlocked,
	titleRank = TitleRanks.rank,
}
local ZERO = BigNum.zero()
local ONE = BigNum.one()
local MAX_FINITE_NUMBER = 1.7976931348623157e308
local TITLE_RANDOM_RADIX = 2 ^ 26
local ESSENCE: Types.CurrencyId = "essence"
local SHARDS: Types.CurrencyId = "shards"
local SHARD_MULT: Types.StatId = "shardMult"

local function growthPower(growth: number, levels: number): Types.BigNum
	local power = growth ^ levels
	return if power < math.huge then BigNum.new(power) else BigNum.powNum(growth, levels)
end

function Formulas.rebirthRequirement(rebirths: number): Types.BigNum
	local rebirth = Config.Rebirth
	return BigNum.mulNum(growthPower(rebirth.requirementGrowth, rebirths), rebirth.baseRequirement)
end

function Formulas.upgradeCost(def: Types.UpgradeDef, level: number): Types.BigNum
	local base = BigNum.new(def.baseCost)
	return BigNum.mul(base, growthPower(def.costGrowth, level))
end

function Formulas.galaxyLevelXp(stage: number, level: number): Types.BigNum
	local def = Config.Space.GALAXY_STAGES[stage]
	return BigNum.mul(BigNum.new(def.xpBase), growthPower(def.xpGrowth, level))
end

function Formulas.treeNodeCost(
	def: Types.TreeNodeDef,
	level: number
): { { currency: Types.CurrencyId, amount: Types.BigNum } }
	local costs = {}
	for i, cost in def.costs do
		costs[i] = {
			currency = cost.currency,
			amount = BigNum.mul(BigNum.new(cost.base), growthPower(cost.growth, level)),
		}
	end
	return costs
end

function Formulas.requirementProgress(
	data: Types.PlayerData,
	req: Types.UnlockRequirement
): (number, number, boolean)
	local target = req.amount
	local current = 0
	if req.kind == "free" then
		return target, target, true
	elseif req.kind == "lifetimeEssence" then
		local essence = data.essenceLifetime
		return math.min(BigNum.toNumber(essence), MAX_FINITE_NUMBER),
			target,
			BigNum.gte(essence, BigNum.new(target))
	elseif req.kind == "ascensions" then
		current = data.ascensions
	elseif req.kind == "transcendences" then
		current = data.transcendences
	elseif req.kind == "galaxyLevel" then
		current = Formulas.galaxyTotalLevel(data.galaxy)
	elseif req.kind == "treeNodes" then
		for _, level in data.trees do
			if level >= 1 then
				current += 1
			end
		end
	end
	return current, target, current >= target
end

function Formulas.voidFeedCounter(currency: Types.CurrencyId): string
	return "voidFed_" .. currency
end

function Formulas.voidGain(
	amount: Types.BigNum,
	voidMult: number,
	previousLogTotal: number?
): (Types.BigNum, number)
	local previous = previousLogTotal or 0
	if amount.m <= 0 then
		return BigNum.zero(), previous
	end

	-- log10(1 + total + amount) = previous + log10(1 + amount / (1 + total)).
	-- Computing the added log separately preserves precision for small feeds into a large total.
	local exponent = math.floor(previous)
	local onePlusTotal = BigNum.fromParts(10 ^ (previous - exponent), exponent)
	local updated = previous + Progression.logOnePlus(BigNum.div(amount, onePlusTotal))
	local before = BigNum.pow(BigNum.new(previous), Config.Space.VOID_EXPONENT)
	local after = BigNum.pow(BigNum.new(updated), Config.Space.VOID_EXPONENT)
	return BigNum.mulNum(BigNum.sub(after, before), voidMult), updated
end

local function totalCost(first: Types.BigNum, growth: number, levels: number): Types.BigNum
	if levels == 0 then
		return BigNum.zero()
	elseif levels == 1 then
		return first
	elseif growth == 1 then
		return BigNum.mulNum(first, levels)
	end

	local delta = growth - 1
	local logGrowth = math.log(growth)
	local x = levels * logGrowth
	if math.abs(x) < 1e-4 then
		-- Evaluate (exp(x) - 1) / delta without cancellation near flat growth.
		local factor = levels * (logGrowth / delta) * (1 + x * (1 / 2 + x * (1 / 6 + x / 24)))
		return BigNum.mulNum(first, factor)
	end
	local power = growth ^ levels
	if power < math.huge then
		local factor = (power - 1) / delta
		if factor < math.huge then
			return BigNum.mulNum(first, factor)
		end
	end
	return BigNum.mul(first, BigNum.divNum(BigNum.sub(growthPower(growth, levels), ONE), delta))
end

function Formulas.maxAffordable(
	def: Types.UpgradeDef,
	level: number,
	budget: Types.BigNum
): (number, Types.BigNum)
	local remaining = def.maxLevel - level
	if remaining <= 0 or BigNum.lt(budget, ZERO) then
		return 0, BigNum.zero()
	end
	local first = Formulas.upgradeCost(def, level)
	if BigNum.lt(budget, first) then
		return 0, BigNum.zero()
	elseif BigNum.isZero(first) then
		return remaining, BigNum.zero()
	end

	local growth = def.costGrowth
	local fullCost = totalCost(first, growth, remaining)
	if BigNum.lte(fullCost, budget) then
		return remaining, fullCost
	end

	local ratio = BigNum.div(budget, first)
	local estimate = if growth == 1
		then BigNum.toNumber(ratio)
		else BigNum.log10(BigNum.add(ONE, BigNum.mulNum(ratio, growth - 1))) / math.log10(
			growth
		)
	local candidate = math.clamp(math.floor(estimate), 1, remaining - 1)
	local cost = totalCost(first, growth, candidate)
	local low, high = 1, remaining - 1
	if BigNum.lte(cost, budget) then
		if candidate == high or BigNum.gt(totalCost(first, growth, candidate + 1), budget) then
			return candidate, cost
		end
		low = candidate + 1
	else
		high = candidate - 1
	end

	-- Check the closed-form estimate against the same prices used for deduction.
	while low < high do
		local middle = low + math.ceil((high - low) / 2)
		if BigNum.lte(totalCost(first, growth, middle), budget) then
			low = middle
		else
			high = middle - 1
		end
	end
	return low, totalCost(first, growth, low)
end

local altars: { [string]: Types.RuneAltarDef } = {}
for _, def in Config.RuneAltars do
	altars[def.id] = def
end

function Formulas.altarUnlocked(data: Types.PlayerData, altarId: string): boolean
	local def = altars[altarId]
	if not def then
		return false
	end
	local _, _, met = Formulas.requirementProgress(data, def.requirement)
	return met
end

-- A cached snapshot avoids recomputing base stats when updating multiple altars.
function Formulas.altarStats(
	data: Types.PlayerData,
	altarId: Types.RuneAltarId,
	stats: Types.DerivedStats?
): RuneFormulas.AltarStats
	return RuneFormulas.altarStats(data, altarId, (stats or Stats.compute(data)).multipliers)
end

function Formulas.rarityBoard(data: Types.PlayerData): {
	current: Types.TitleDef?,
	next: Types.TitleDef?,
	currentRank: number,
	nextRank: number?,
}
	local rank = data.bestTitleRank
	local nextTitle = TitleRanks.at(rank + 1)
	return {
		current = TitleRanks.at(rank),
		next = nextTitle,
		currentRank = rank,
		nextRank = if nextTitle then rank + 1 else nil,
	}
end

function Formulas.ultraRareTitleLuck(luck: number): number
	if not (luck > 0) then
		return 0
	end
	local knee = Config.ULTRA_RARE_TITLE_LUCK_KNEE
	if luck <= knee then
		return luck
	end
	local limit = Config.ULTRA_RARE_TITLE_LUCK_LIMIT
	local headroom = limit - knee
	return limit - headroom * (headroom / (luck - knee + headroom))
end

local function sampleTitleChance(probability: number, rng: Random): boolean
	-- Compare successive base-2^26 digits with the probability's digits. Only the
	-- bucket containing the boundary needs another draw, even for 1-in-10B odds.
	while probability > 0 and probability < 1 do
		local scaled = probability * TITLE_RANDOM_RADIX
		local boundary = math.floor(scaled)
		local draw = rng:NextInteger(0, TITLE_RANDOM_RADIX - 1)
		if draw ~= boundary then
			return draw < boundary
		end
		probability = scaled - boundary
	end
	return probability >= 1
end

function Formulas.rollTitle(luck: number, rng: Random): string
	local ultraLuck = Formulas.ultraRareTitleLuck(luck)
	for rank = #Config.Titles, 2, -1 do
		local def = assert(TitleRanks.at(rank))
		local effectiveLuck = if def.chance >= Config.ULTRA_RARE_TITLE_ODDS then ultraLuck else luck
		if sampleTitleChance(effectiveLuck / def.chance, rng) then
			return def.id
		end
	end
	return assert(TitleRanks.at(1)).id
end

local function estimatedEssence(
	data: Types.PlayerData,
	stats: Types.DerivedStats,
	seconds: number,
	rate: number
): Types.BigNum
	local fieldMultiplier = 0
	for _, field in Config.Fields do
		if data.zones[field.zone] then
			fieldMultiplier = math.max(fieldMultiplier, field.valueMult)
		end
	end
	local estimatedSpawns = seconds / stats.spawnInterval
	local essencePerSpawn = math.min(stats.spawnAmount, stats.fieldCapacity)
	local estimatedValue = BigNum.mulNum(stats.essenceValue, fieldMultiplier)
	return BigNum.floor(BigNum.mulNum(estimatedValue, estimatedSpawns * essencePerSpawn * rate))
end

function Formulas.offlineEarnings(
	data: Types.PlayerData,
	stats: Types.DerivedStats,
	seconds: number
): Types.BigNum
	return estimatedEssence(
		data,
		stats,
		math.clamp(seconds, 0, Config.OFFLINE_CAP_SECONDS),
		Config.OFFLINE_RATE
	)
end

function Formulas.shopEssence(
	data: Types.PlayerData,
	stats: Types.DerivedStats,
	seconds: number
): Types.BigNum
	return estimatedEssence(data, stats, seconds, 1)
end

function Formulas.applyShopAscension(
	data: Types.PlayerData,
	stats: Types.DerivedStats
): Types.BigNum
	local shards = stats.shardGain
	if not stats.canAscend then
		data.essenceThisAscension = stats.ascendRequirement
		shards = Progression.shardGain(data, stats.multipliers[SHARD_MULT])
	end
	data.currencies[SHARDS] = BigNum.add(data.currencies[SHARDS], shards)
	data.currencies[ESSENCE] = BigNum.zero()
	data.essenceThisAscension = BigNum.zero()
	data.rebirths = 0
	data.ascensions += 1
	if not stats.keepEssenceUpgrades then
		for _, def in Config.Upgrades do
			if
				def.board == "essence"
				and not (stats.keepSpawnUpgrades and Shop.SKIP_ASCENSION_KEEP_UPGRADES[def.id])
			then
				data.upgrades[def.id] = nil
			end
		end
	end
	return shards
end

function Formulas.achievementProgress(
	data: Types.PlayerData,
	id: Achievements.AchievementId
): Types.BigNum
	if id == "essenceCollected" then
		return data.essenceLifetime
	elseif id == "runesOpened" then
		return BigNum.new(data.runesOpenedTotal)
	elseif id == "ascensions" then
		local delta = math.max(0, data.ascensions - (data.counters.ascensionsTracked or 0))
		return BigNum.new((data.counters.ascensionsLifetime or 0) + delta)
	elseif id == "rebirths" then
		return BigNum.new(data.rebirthsLifetime)
	elseif id == "titlesRolled" then
		return BigNum.new(data.titleRolls)
	elseif id == "firstUltraRareTitle" then
		local bestOwned = TitleRanks.at(TitleRanks.bestOwned(data.titles))
		return if bestOwned and bestOwned.chance >= Config.ULTRA_RARE_TITLE_ODDS then ONE else ZERO
	end
	return BigNum.new(data.counters.starsCollected or 0)
end

function Formulas.achievementThreshold(def: Achievements.Definition, level: number): Types.BigNum
	local offset = math.clamp(level, 1, Achievements.maxLevel(def)) - 1
	if def.id == "essenceCollected" then
		return BigNum.mulNum(BigNum.powNum(def.growth, offset), def.base)
	end
	return BigNum.new(math.ceil(def.base * def.growth ^ offset) + offset)
end

function Formulas.achievementLevel(
	def: Achievements.Definition,
	progress: Types.BigNum,
	current: number
): number
	local maxLevel = Achievements.maxLevel(def)
	if
		current >= maxLevel
		or not BigNum.gte(progress, Formulas.achievementThreshold(def, current + 1))
	then
		return current
	end
	local low, high = current + 1, maxLevel
	while low < high do
		local mid = math.ceil((low + high) / 2)
		if BigNum.gte(progress, Formulas.achievementThreshold(def, mid)) then
			low = mid
		else
			high = mid - 1
		end
	end
	return low
end

return Formulas
