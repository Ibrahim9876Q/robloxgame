--!strict
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

local ProgressionFormulas = {}
local ONE = BigNum.one()
local REBIRTH = Config.Rebirth
local ESSENCE: Types.CurrencyId = "essence"
local REBIRTH_POINTS: Types.CurrencyId = "shards"
local AETHER: Types.CurrencyId = "aether"
local ASCEND_BASE = table.freeze(BigNum.new(Config.ASCEND_REQUIREMENT))
local TRANSCEND_REQUIREMENT = BigNum.new(Config.TRANSCEND_ESSENCE_REQUIREMENT)
local LATE_COST_LOG = math.log10(REBIRTH.lateCostBase)
local LATE_GROWTH_LOG = math.log10(REBIRTH.lateCostGrowth)

function ProgressionFormulas.rebirthCost(rebirths: number, count: number): Types.BigNum
	local introductory = math.min(count, math.max(0, REBIRTH.introCount - rebirths))
	local growing = count - introductory
	local first = math.max(0, rebirths - REBIRTH.introCount) + 1
	local steps = growing - 1
	-- Sum (first + i)^2 over i = 0 .. growing - 1, avoiding subtraction of large totals.
	local squares = growing * (first * (first + steps) + steps * (2 * steps + 1) / 6)
	local cost = BigNum.new(count * REBIRTH.baseRequirement + REBIRTH.quadraticCost * squares)
	local lateCount = math.min(count, math.max(0, rebirths + count - REBIRTH.lateCostStart))
	if lateCount == 0 then
		return cost
	end
	local lateOwned = math.max(0, rebirths - REBIRTH.lateCostStart)
	local firstSurcharge =
		BigNum.mulNum(BigNum.powNum(REBIRTH.lateCostGrowth, lateOwned), REBIRTH.lateCostBase)
	if lateCount == 1 then
		return BigNum.add(cost, firstSurcharge)
	end
	local growth = BigNum.powNum(REBIRTH.lateCostGrowth, lateCount)
	local sum = BigNum.divNum(BigNum.sub(growth, ONE), REBIRTH.lateCostGrowth - 1)
	return BigNum.add(cost, BigNum.mul(firstSurcharge, sum))
end

function ProgressionFormulas.rebirthRequirement(rebirths: number): Types.BigNum
	return ProgressionFormulas.rebirthCost(rebirths, 1)
end

function ProgressionFormulas.rebirthCount(data: Types.PlayerData): (number, Types.BigNum)
	local wallet = data.currencies[ESSENCE]
	local limit = REBIRTH.maxCount - data.rebirthsLifetime
	local requirement = ProgressionFormulas.rebirthRequirement(data.rebirths)
	if limit <= 0 or not BigNum.gte(wallet, requirement) then
		return 0, requirement
	end
	local estimate = math.ceil(BigNum.toNumber(BigNum.divNum(wallet, REBIRTH.baseRequirement)))
	-- The last Rebirth's surcharge by itself cannot exceed the full wallet.
	local lateEstimate = REBIRTH.lateCostStart
		+ math.max(0, math.ceil((BigNum.log10(wallet) - LATE_COST_LOG) / LATE_GROWTH_LOG) + 1)
		- data.rebirths
	local low, high = 1, math.min(limit, estimate, lateEstimate)
	while low < high do
		local mid = low + math.ceil((high - low) / 2)
		if BigNum.gte(wallet, ProgressionFormulas.rebirthCost(data.rebirths, mid)) then
			low = mid
		else
			high = mid - 1
		end
	end
	return low, requirement
end

function ProgressionFormulas.rebirthPointGain(count: number, multiplier: number): Types.BigNum
	return BigNum.new(math.floor(count * REBIRTH.pointsPerRebirth * multiplier))
end

type ResetPolicy = typeof(REBIRTH.reset)

local function applyReset(
	data: Types.PlayerData,
	reset: ResetPolicy,
	keepSpawnUpgrades: boolean?,
	keepEssenceUpgrades: boolean?
)
	for _, def in Config.Currencies do
		if reset.currencies[def.id] then
			data.currencies[def.id] = BigNum.zero()
		end
	end
	for _, def in Config.Upgrades do
		local kept = def.board == "essence"
			and (
				keepEssenceUpgrades
				or (keepSpawnUpgrades and REBIRTH.ascension.keepSpawnUpgrades[def.id])
			)
		if reset.upgradeBoards[def.board] and not kept then
			data.upgrades[def.id] = nil
		end
	end
	local fields = reset.profileFields
	if fields.essenceThisAscension then
		data.essenceThisAscension = BigNum.zero()
	end
	if fields.rebirths then
		data.rebirths = 0
	end
	if fields.ascensions then
		data.ascensions = 0
	end
end

function ProgressionFormulas.applyRebirth(
	data: Types.PlayerData,
	count: number,
	points: Types.BigNum
)
	applyReset(data, REBIRTH.reset)
	data.rebirths += count
	data.rebirthsLifetime += count
	data.currencies[REBIRTH_POINTS] = BigNum.add(data.currencies[REBIRTH_POINTS], points)
end

function ProgressionFormulas.lifetimeAscensions(data: Types.PlayerData): number
	local counters = data.counters
	local delta = math.max(0, data.ascensions - (counters.ascensionsTracked or 0))
	return math.clamp((counters.ascensionsLifetime or 0) + delta, data.ascensions, REBIRTH.maxCount)
end

function ProgressionFormulas.ascensionMultiplier(ascensions: number): number
	return 1 + REBIRTH.ascension.bonusPerAscension * ascensions
end

local function eraScale(transcendences: number): Types.BigNum
	return BigNum.powNum(Config.ASCEND_TRANSCENDENCE_GROWTH, math.sqrt(transcendences))
end

function ProgressionFormulas.ascendRequirement(
	ascensions: number,
	transcendences: number?
): Types.BigNum
	local requirement = if ascensions == 0
		then ASCEND_BASE
		else BigNum.mul(
			ASCEND_BASE,
			BigNum.powNum(
				Config.ASCEND_REQUIREMENT_GROWTH,
				ascensions ^ Config.ASCEND_REQUIREMENT_EXPONENT
			)
		)
	if ascensions >= Config.ASCEND_TWILIGHT_THRESHOLD then
		requirement = BigNum.mulNum(requirement, Config.ASCEND_TWILIGHT_REQUIREMENT_MULT)
	end
	return if transcendences and transcendences > 0
		then BigNum.mul(requirement, eraScale(transcendences))
		else requirement
end

function ProgressionFormulas.galaxyTotalLevel(galaxy: Types.GalaxyState): number
	local total = galaxy.level
	for stage = 1, galaxy.stage - 1 do
		total += Config.Space.GALAXY_STAGES[stage].maxLevel
	end
	return total
end

function ProgressionFormulas.applyAscension(
	data: Types.PlayerData,
	stats: Types.DerivedStats
): Types.AscensionResult
	local lifetime = ProgressionFormulas.lifetimeAscensions(data) + 1
	applyReset(data, REBIRTH.ascension.reset, stats.keepSpawnUpgrades, stats.keepEssenceUpgrades)
	data.ascensions = math.min(data.ascensions + 1, REBIRTH.maxCount)
	data.counters.ascensionsTracked = data.ascensions
	data.counters.ascensionsLifetime = math.min(lifetime, REBIRTH.maxCount)
	return {
		ascensions = data.ascensions,
		tier = ProgressionFormulas.essenceTier(data.ascensions),
		multiplier = ProgressionFormulas.ascensionMultiplier(data.counters.ascensionsLifetime),
	}
end

function ProgressionFormulas.applyTranscendence(data: Types.PlayerData, aether: Types.BigNum)
	data.counters.ascensionsLifetime = ProgressionFormulas.lifetimeAscensions(data)
	applyReset(data, REBIRTH.transcendence.reset)
	data.counters.ascensionsTracked = data.ascensions
	data.transcendences += 1
	data.currencies[AETHER] = BigNum.add(data.currencies[AETHER], aether)
end

function ProgressionFormulas.aetherGain(data: Types.PlayerData, multiplier: number?): Types.BigNum
	local essence = data.essenceThisAscension
	if
		data.ascensions < Config.TRANSCEND_MIN_ASCENSIONS
		or BigNum.lt(essence, TRANSCEND_REQUIREMENT)
	then
		return BigNum.zero()
	end
	local ascensions = BigNum.divNum(BigNum.new(data.ascensions), Config.TRANSCEND_MIN_ASCENSIONS)
	local base = BigNum.mulNum(
		BigNum.pow(ascensions, Config.TRANSCEND_AETHER_EXPONENT),
		BigNum.log10(BigNum.div(essence, TRANSCEND_REQUIREMENT)) + 1
	)
	return BigNum.mulNum(BigNum.floor(base), multiplier or 1)
end

function ProgressionFormulas.essenceTier(ascensions: number): number
	local tiers = Config.EssenceTiers
	for i = #tiers, 1, -1 do
		if ascensions >= tiers[i].ascensionsRequired then
			return tiers[i].index
		end
	end
	return tiers[1].index
end

-- log(1 + x) loses small positive balances to rounding when computed via BigNum.add.
function ProgressionFormulas.logOnePlus(amount: Types.BigNum): number
	if amount.m <= 0 then
		return 0
	elseif amount.e < 0 then
		local value = BigNum.toNumber(amount)
		local sum = 1 + value
		return if sum == 1 then value / math.log(10) else math.log10(sum) * (value / (sum - 1))
	end
	return BigNum.log10(BigNum.add(ONE, amount))
end

function ProgressionFormulas.auraPower(essence: Types.BigNum, bonus: number): number
	return math.clamp(
		ProgressionFormulas.logOnePlus(essence) / Config.Space.AURA_POWER_LOG_CAP + bonus,
		0,
		1
	)
end

return ProgressionFormulas
