--!strict
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Formulas = require(script.Parent.Formulas)
local Types = require(script.Parent.Types)

local Stats = {}
local ASCEND_REQUIREMENT = table.freeze(BigNum.new(Config.ASCEND_REQUIREMENT))
local TRANSCEND_REQUIREMENT = table.freeze(BigNum.new(Config.TRANSCEND_ESSENCE_REQUIREMENT))
local titleMultipliers: { [string]: number } = {}
for _, title in Config.Titles do
	titleMultipliers[title.id] = title.essenceMult
end

local BASE_STATS: { [string]: number } = table.freeze({
	essenceMult = 1,
	spawnSpeed = 1,
	spawnAmount = Config.BASE_SPAWN_AMOUNT,
	fieldCapacity = Config.BASE_FIELD_CAPACITY,
	collectRange = Config.BASE_COLLECT_RANGE,
	walkSpeed = Config.BASE_WALK_SPEED,
	shardMult = 1,
	magnetLevel = 0,
	keepSpawnUpgrades = 0,
	runeSpeed = 1,
	runeBulk = Config.BASE_RUNE_BULK,
	runeLuck = 1,
	runeDustMult = 1,
	energyMult = 1,
	titleLuck = 1,
	titleIndex = 1,
	runeIndex = 1,
	aetherMult = 1,
	keepEssenceUpgrades = 0,
	autoAscend = 0,
})

local function collectionMultiplier(counts: { [string]: number }, bonus: number): number
	local uniqueCount = 0
	for _, count in counts do
		if count > 0 then
			uniqueCount += 1
		end
	end
	return (1 + bonus) ^ uniqueCount
end

function Stats.compute(data: Types.PlayerData): Types.DerivedStats
	local values = table.clone(BASE_STATS)
	for _, def in Config.Upgrades do
		local level = math.clamp(data.upgrades[def.id] or 0, 0, def.maxLevel)
		if level > 0 then
			local effect = def.effect
			local stat: Types.StatId = effect.stat
			if effect.kind == "mult" then
				values[stat] *= effect.perLevel ^ level
			elseif effect.kind == "add" then
				values[stat] += effect.perLevel * level
			else
				values[stat] = 1
			end
		end
	end

	for _, def in Config.Runes do
		local count = data.runes[def.id] or 0
		if count > 0 then
			local boost = Formulas.runeBoost(def, count)
			if Formulas.isAdditiveRuneStat(def.stat) then
				values[def.stat] += boost
			else
				values[def.stat] *= boost
			end
		end
	end

	for _, milestone in Config.RuneMilestones do
		if data.runesOpenedTotal >= milestone.totalOpened then
			if milestone.kind == "mult" then
				values[milestone.stat] *= milestone.amount
			else
				values[milestone.stat] += milestone.amount
			end
		end
	end

	values.titleIndex = collectionMultiplier(data.titles, Config.TITLE_INDEX_BONUS)
	values.runeIndex = collectionMultiplier(data.runes, Config.RUNE_INDEX_BONUS)
	values.essenceMult *= values.titleIndex * values.runeIndex

	local tier = Formulas.essenceTier(data.ascensions)
	local title = data.equippedTitle
	if title then
		values.essenceMult *= titleMultipliers[title] or 1
	end
	values.essenceMult *= Config.EssenceTiers[tier].valueMult
	values.spawnAmount = math.max(Config.BASE_SPAWN_AMOUNT, math.floor(values.spawnAmount))
	values.fieldCapacity = math.clamp(
		math.floor(values.fieldCapacity),
		Config.BASE_FIELD_CAPACITY,
		Config.MAX_FIELD_CAPACITY
	)
	values.collectRange = math.max(Config.BASE_COLLECT_RANGE, values.collectRange)
	values.walkSpeed = math.max(Config.BASE_WALK_SPEED, values.walkSpeed)
	values.runeBulk = math.max(Config.BASE_RUNE_BULK, math.floor(values.runeBulk))

	local magnetInterval: number? = nil
	if values.magnetLevel > 0 then
		magnetInterval = math.max(
			Config.MIN_SPAWN_INTERVAL,
			Config.MAGNET_BASE_INTERVAL - (values.magnetLevel - 1) * Config.MAGNET_STEP
		)
	end

	return {
		essenceTier = tier,
		essenceValue = BigNum.mulNum(BigNum.new(Config.BASE_ESSENCE_VALUE), values.essenceMult),
		spawnInterval = math.max(
			Config.MIN_SPAWN_INTERVAL,
			Config.BASE_SPAWN_INTERVAL / values.spawnSpeed
		),
		spawnAmount = values.spawnAmount,
		fieldCapacity = values.fieldCapacity,
		collectRange = values.collectRange,
		walkSpeed = values.walkSpeed,
		magnetInterval = magnetInterval,
		shardGain = Formulas.shardGain(data, values.shardMult),
		canAscend = BigNum.gte(data.essenceThisAscension, ASCEND_REQUIREMENT),
		ascendRequirement = ASCEND_REQUIREMENT,
		aetherGain = Formulas.aetherGain(data, values.aetherMult),
		canTranscend = data.ascensions >= Config.TRANSCEND_MIN_ASCENSIONS
			and BigNum.gte(data.essenceThisAscension, TRANSCEND_REQUIREMENT),
		energyPerSecond = BigNum.mulNum(
			BigNum.new(Config.BASE_ENERGY_PER_SECOND),
			values.energyMult
		),
		runeInterval = math.max(
			Config.MIN_RUNE_INTERVAL,
			Config.BASE_RUNE_INTERVAL / values.runeSpeed
		),
		runeBulk = values.runeBulk,
		runeLuck = values.runeLuck,
		runeDustMult = values.runeDustMult,
		titleLuck = values.titleLuck,
		titleRollCooldown = math.max(Config.MIN_TITLE_COOLDOWN, Config.BASE_TITLE_COOLDOWN),
		keepSpawnUpgrades = values.keepSpawnUpgrades > 0,
		keepEssenceUpgrades = values.keepEssenceUpgrades > 0,
		autoAscendUnlocked = values.autoAscend > 0,
		-- All keys come from the base stats and stat IDs in Config.
		multipliers = (values :: unknown) :: { [Types.StatId]: number },
	}
end

return Stats
