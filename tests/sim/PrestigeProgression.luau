--!strict
local Types = require("../../src/shared/Types")
local Modules = require("../SharedModules")

type BigNum = Types.BigNum
type Data = Types.PlayerData
type Stats = Types.DerivedStats
type Upgrade = Types.UpgradeDef

local C, B, S, F = Modules.Config, Modules.BigNum, Modules.Stats, Modules.Formulas
local FIELD_HARVEST_SHARE = 0.70
local SWEEP_SECONDS = 4
local MAX_PAYBACK_SECONDS = 360
local ESSENCE: Types.CurrencyId = "essence"
local SHARDS: Types.CurrencyId = "shards"
local ENERGY: Types.CurrencyId = "energy"
local AETHER: Types.CurrencyId = "aether"
local SHARD_MULT: Types.StatId = "shardMult"
local AETHER_MULT: Types.StatId = "aetherMult"

local Economy = { maxPaybackSeconds = MAX_PAYBACK_SECONDS }

function Economy.essenceRate(
	stats: Stats,
	fieldMultiplier: number,
	fieldTime: number
): (BigNum, number)
	local coverage = stats.walkSpeed / C.BASE_WALK_SPEED * stats.collectRange / C.BASE_COLLECT_RANGE
	local spawns = math.min(
		stats.spawnAmount / stats.spawnInterval,
		stats.fieldCapacity * coverage / SWEEP_SECONDS
	)
	local manual = spawns * (1 - (1 - FIELD_HARVEST_SHARE) / math.sqrt(coverage))
	local magnet = if stats.magnetInterval then C.MAGNET_COLLECT_COUNT / stats.magnetInterval else 0
	local collected = (manual + math.min(spawns - manual, magnet)) * fieldTime
	return B.mulNum(stats.essenceValue, collected * fieldMultiplier), collected
end

local function timeTo(target: BigNum, balance: BigNum, rate: BigNum): number
	if B.gte(balance, target) then
		return 0
	end
	return B.toNumber(B.div(B.sub(target, balance), rate))
end

function Economy.progressTargets(data: Data, stats: Stats, rate: BigNum): (number, boolean)
	if data.ascensions >= C.TRANSCEND_MIN_ASCENSIONS then
		local untilRequirement =
			timeTo(B.new(C.TRANSCEND_ESSENCE_REQUIREMENT), data.essenceThisAscension, rate)
		return math.min(MAX_PAYBACK_SECONDS, untilRequirement), false
	end
	local untilAscend = timeTo(stats.ascendRequirement, data.essenceThisAscension, rate)
	return math.min(MAX_PAYBACK_SECONDS, untilAscend), stats.canAscend
end

local function gain(after: number, before: number): number
	return after / before - 1
end

local function utility(old: Stats, new: Stats, oldRate: BigNum, newRate: BigNum, data: Data): number
	local value = B.toNumber(B.div(newRate, oldRate)) - 1
	if data.zones.rune_sanctum then
		value += 0.6 * gain(new.runeBulk / new.runeInterval, old.runeBulk / old.runeInterval)
		value += 0.25 * gain(new.runeLuck, old.runeLuck)
		value += 0.5 * gain(new.runeDustMult, old.runeDustMult)
	end
	if data.zones.storm_spire then
		value += 0.6 * (B.toNumber(B.div(new.energyPerSecond, old.energyPerSecond)) - 1)
	end
	if data.zones.aura_shrine then
		value += 0.45 * gain(new.titleLuck, old.titleLuck)
	end
	value += 0.8 * gain(new.multipliers[SHARD_MULT], old.multipliers[SHARD_MULT])
	value += 0.7 * gain(new.multipliers[AETHER_MULT], old.multipliers[AETHER_MULT])
	if new.keepSpawnUpgrades and not old.keepSpawnUpgrades then
		value += 0.75
	end
	if new.keepEssenceUpgrades and not old.keepEssenceUpgrades then
		value += 1
	end
	if new.autoAscendUnlocked and not old.autoAscendUnlocked then
		value += 0.30
	end
	return value
end

function Economy.buy(
	data: Data,
	stats: Stats,
	purchases: { [string]: number },
	rate: BigNum,
	fieldMultiplier: number,
	fieldTime: number,
	horizon: number
)
	local options: { [Types.CurrencyId]: { def: Upgrade, score: BigNum, cost: BigNum } } = {}
	local paybackBudget = B.mulNum(rate, horizon)
	for _, def in C.Upgrades do
		local level = data.upgrades[def.id] or 0
		if level >= def.maxLevel then
			continue
		end
		local cost = F.upgradeCost(def, level)
		if not B.gte(data.currencies[def.currency], cost) then
			continue
		end
		local previous = data.upgrades[def.id]
		data.upgrades[def.id] = level + 1
		local nextStats = S.compute(data)
		data.upgrades[def.id] = previous
		local nextRate = Economy.essenceRate(nextStats, fieldMultiplier, fieldTime)
		local benefit = utility(stats, nextStats, rate, nextRate, data)
		if benefit <= 0 then
			continue
		end
		if def.currency == ESSENCE and B.lt(B.mulNum(paybackBudget, benefit), cost) then
			continue
		end
		local score = B.div(B.new(benefit), cost)
		local current = options[def.currency]
		if not current or B.gt(score, current.score) then
			options[def.currency] = { def = def, score = score, cost = cost }
		end
	end
	-- Each currency has its own budget, so take its best affordable marginal upgrade.
	for _, currency in C.Currencies do
		local option = options[currency.id]
		if option then
			local id = option.def.id
			data.currencies[currency.id] = B.sub(data.currencies[currency.id], option.cost)
			data.upgrades[id] = (data.upgrades[id] or 0) + 1
			purchases[id] = (purchases[id] or 0) + 1
		end
	end
end

function Economy.reset(data: Data, stats: Stats, transcend: boolean)
	data.currencies[ESSENCE] = B.zero()
	data.essenceThisAscension = B.zero()
	if transcend then
		data.ascensions = 0
		data.transcendences += 1
		data.currencies[SHARDS] = B.zero()
		data.currencies[ENERGY] = B.zero()
		data.currencies[AETHER] = B.add(data.currencies[AETHER], stats.aetherGain)
	else
		data.ascensions += 1
		data.currencies[SHARDS] = B.add(data.currencies[SHARDS], stats.shardGain)
	end
	for _, def in C.Upgrades do
		local kept = stats.keepEssenceUpgrades
			or (stats.keepSpawnUpgrades and (def.id == "ess_spawn" or def.id == "ess_bulk"))
		if
			(def.board == "essence" and (transcend or not kept))
			or (transcend and (def.board == "ascension" or def.board == "energy"))
		then
			data.upgrades[def.id] = nil
		end
	end
end

return Economy
