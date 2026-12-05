--!strict
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

local ProgressionFormulas = {}
local ONE = BigNum.one()
local ASCEND_BASE = table.freeze(BigNum.new(Config.ASCEND_REQUIREMENT))
local TRANSCEND_REQUIREMENT = BigNum.new(Config.TRANSCEND_ESSENCE_REQUIREMENT)

function ProgressionFormulas.rebirthMultiplier(rebirths: number): number
	return 1 + Config.Rebirth.bonusPerRebirth * rebirths
end

function ProgressionFormulas.applyRebirth(data: Types.PlayerData)
	local reset = Config.Rebirth.reset
	for _, def in Config.Currencies do
		if reset.currencies[def.id] then
			data.currencies[def.id] = BigNum.zero()
		end
	end
	for _, def in Config.Upgrades do
		if reset.upgradeBoards[def.board] then
			data.upgrades[def.id] = nil
		end
	end
	data.rebirths += 1
	data.rebirthsLifetime += 1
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

function ProgressionFormulas.shardGain(data: Types.PlayerData, multiplier: number?): Types.BigNum
	local scaled = BigNum.divNum(data.essenceThisAscension, Config.ASCEND_SHARD_DIVISOR)
	if data.transcendences > 0 then
		scaled = BigNum.div(scaled, eraScale(data.transcendences))
	end
	local base = BigNum.floor(BigNum.pow(scaled, Config.ASCEND_SHARD_EXPONENT))
	return BigNum.mulNum(base, multiplier or 1)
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
