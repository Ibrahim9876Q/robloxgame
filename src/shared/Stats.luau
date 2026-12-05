--!strict
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Achievements = require(script.Parent.Config.Achievements)
local Shop = require(script.Parent.Config.Shop)
local Progression = require(script.Parent.ProgressionFormulas)
local RuneFormulas = require(script.Parent.RuneFormulas)
local TitleRanks = require(script.Parent.TitleRanks)
local Types = require(script.Parent.Types)

local Stats = {}
type OwnedPasses = { [string]: boolean }
local ownedByProfile = setmetatable({} :: { [Types.PlayerData]: OwnedPasses? }, { __mode = "k" })
local Space = Config.Space
local classBonuses: { [Types.ClassId]: Types.UpgradeEffect } = {}
for _, class in Config.Classes do
	classBonuses[class.id] = class.bonus
end
local globalRuneMilestones: { Types.RuneMilestoneDef } = {}
for _, milestone in Config.RuneMilestones do
	if milestone.stat and not RuneFormulas.isAltarStat(milestone.stat) then
		table.insert(globalRuneMilestones, milestone)
	end
end

local ESSENCE: Types.CurrencyId = "essence"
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
	stardustMult = 1,
	starSpawnSpeed = 1,
	starCapacity = Space.BASE_STAR_CAPACITY,
	galaxyFeedMult = 1,
	moonstoneMult = 1,
	mineSpeed = 1,
	nebulaMult = 1,
	siphonRange = Space.BASE_SIPHON_RANGE,
	cometMult = 1,
	cometFrequency = 1,
	solarMult = 1,
	voidMult = 1,
	starlightMult = 1,
	quasarMult = 1,
	auraPower = 0,
})

local function applyEffect(values: { [string]: number }, effect: Types.UpgradeEffect, level: number)
	local stat = effect.stat
	if effect.kind == "mult" then
		values[stat] *= effect.perLevel ^ level
	elseif effect.kind == "add" then
		values[stat] += effect.perLevel * level
	else
		values[stat] = 1
	end
end

local function spaceStats(values: { [string]: number }, galaxyStage: number): Types.SpaceStats
	return {
		stardustValue = BigNum.new(Space.BASE_STARDUST_VALUE * values.stardustMult),
		starSpawnInterval = math.max(
			Space.MIN_STAR_INTERVAL,
			Space.BASE_STAR_INTERVAL / values.starSpawnSpeed
		),
		starCapacity = values.starCapacity,
		galaxyFeedMult = values.galaxyFeedMult,
		moonstonePerHit = BigNum.new(Space.BASE_MOONSTONE_PER_HIT * values.moonstoneMult),
		mineInterval = math.max(
			Space.MIN_MINE_INTERVAL,
			Space.BASE_MINE_INTERVAL / values.mineSpeed
		),
		nebulaPerSecond = BigNum.new(Space.BASE_NEBULA_PER_SECOND * values.nebulaMult),
		siphonRange = values.siphonRange,
		cometValue = BigNum.new(Space.BASE_COMET_VALUE * values.cometMult),
		cometInterval = math.max(
			Space.MIN_COMET_INTERVAL,
			Space.BASE_COMET_INTERVAL / values.cometFrequency
		),
		solarPerSecond = BigNum.new(Space.BASE_SOLAR_PER_SECOND * values.solarMult),
		voidMult = values.voidMult,
		starlightPerConstellation = BigNum.new(Space.BASE_STARLIGHT * values.starlightMult),
		quasarPerEvolve = BigNum.new(Space.GALAXY_STAGES[galaxyStage].quasar * values.quasarMult),
	}
end

local function collectionMultiplier(counts: { [string]: number }, bonus: number): number
	local uniqueCount = 0
	for _, count in counts do
		if count > 0 then
			uniqueCount += 1
		end
	end
	return 1 + bonus * uniqueCount
end

local function taperMultiplier(value: number, knee: number, exponent: number): number
	return if value > knee then knee * (value / knee) ^ exponent else value
end

function Stats.setOwnedPasses(data: Types.PlayerData, owned: OwnedPasses?)
	ownedByProfile[data] = owned
end

function Stats.shopPerks(data: Types.PlayerData): (number, number, string?, string?)
	local owned = ownedByProfile[data]
	local clones = if owned and owned.runeClone then Shop.EXTRA_RUNE_CLONES else 0
	local slots = Shop.BASE_TITLE_SLOTS
		+ (if owned and owned.extraTitleSlot then Shop.EXTRA_TITLE_SLOTS else 0)
	if owned and owned.vip then
		return clones, slots, Shop.VIP_TITLE, Shop.VIP_CHAT_TAG
	end
	return clones, slots, nil, nil
end

function Stats.surgeExpiry(data: Types.PlayerData, surge: Shop.Surge, now: number): number
	local expiry = data.counters[surge.counter] or 0
	local paidCounter = surge.paidSecondsCounter
	local remaining = if paidCounter then data.counters[paidCounter] or 0 else 0
	return if remaining > 0 then math.max(now, expiry) + remaining else expiry
end

function Stats.compute(data: Types.PlayerData, timestamp: number?): Types.DerivedStats
	local values = table.clone(BASE_STATS)
	for _, def in Config.Upgrades do
		local level = math.clamp(data.upgrades[def.id] or 0, 0, def.maxLevel)
		if level > 0 then
			applyEffect(values, def.effect, level)
		end
	end
	if next(data.trees) then
		for _, def in Config.Trees do
			local owned = data.trees[def.id] or 0
			if owned > 0 then
				applyEffect(values, def.effect, math.min(owned, def.maxLevel))
			end
		end
	end
	applyEffect(values, classBonuses[data.classId], 1)
	values.essenceMult *= 1 + Space.GALAXY_ESSENCE_BONUS_PER_LEVEL * Progression.galaxyTotalLevel(
		data.galaxy
	)

	for _, def in Config.Runes do
		local count = data.runes[def.id] or 0
		if count > 0 then
			for _, boost in def.boosts do
				local amount = RuneFormulas.runeBoost(def, boost, count)
				if boost.kind == "add" then
					values[boost.stat] += amount
				else
					values[boost.stat] *= amount
				end
			end
		end
	end

	for _, milestone in globalRuneMilestones do
		local progress = data.runeAltars[milestone.altar]
		local stat = milestone.stat
		if stat and progress and progress.opened >= milestone.opened then
			if milestone.kind == "mult" then
				values[stat] *= milestone.amount
			elseif milestone.kind == "add" then
				values[stat] += milestone.amount
			end
		end
	end

	values.titleIndex = collectionMultiplier(data.titles, Config.TITLE_INDEX_BONUS)
	values.runeIndex = collectionMultiplier(data.runes, Config.RUNE_INDEX_BONUS)
	values.essenceMult *= values.titleIndex * values.runeIndex

	for _, def in Achievements.Definitions do
		local level = math.clamp(data.achievements[def.id] or 0, 0, Achievements.maxLevel(def))
		values[def.stat] *= 1 + level * def.bonusPerLevel
	end
	local title = TitleRanks.at(data.bestTitleRank)
	if title then
		values.essenceMult *= title.essenceMult
	end
	for stat, limit in Config.STACKING_LIMITS do
		values[stat] = taperMultiplier(values[stat], limit.knee, limit.exponent)
	end
	local lateLimit = Config.LATE_ESSENCE_STACKING_LIMIT
	values.essenceMult = taperMultiplier(values.essenceMult, lateLimit.knee, lateLimit.exponent)

	local owned = ownedByProfile[data]
	if owned then
		for _, pass in Shop.Passes do
			local perk = pass.perk
			if perk and owned[pass.key] then
				values[perk.stat] *= perk.amount
			end
		end
	end
	local now = timestamp or os.time()
	for _, surge in Shop.Surges do
		if Stats.surgeExpiry(data, surge, now) > now then
			values[surge.stat] *= surge.multiplier
		end
	end

	local tier = Progression.essenceTier(data.ascensions)
	local ascendRequirement = Progression.ascendRequirement(data.ascensions, data.transcendences)
	local lifetimeAscensions = Progression.lifetimeAscensions(data)
	local ascensionMultiplier = Progression.ascensionMultiplier(lifetimeAscensions)
	local maxCount = Config.Rebirth.maxCount
	values.essenceMult *= Config.EssenceTiers[tier].valueMult * ascensionMultiplier
	values.spawnAmount = math.max(Config.BASE_SPAWN_AMOUNT, math.floor(values.spawnAmount))
	values.fieldCapacity = math.clamp(
		math.floor(values.fieldCapacity),
		Config.BASE_FIELD_CAPACITY,
		Config.MAX_FIELD_CAPACITY
	)
	values.collectRange = math.max(Config.BASE_COLLECT_RANGE, values.collectRange)
	values.walkSpeed = math.max(Config.BASE_WALK_SPEED, values.walkSpeed)
	values.runeBulk = math.max(Config.BASE_RUNE_BULK, math.floor(values.runeBulk))
	if owned and owned.runeClone then
		values.runeBulk *= 1 + Shop.EXTRA_RUNE_CLONES
	end
	values.starCapacity = math.clamp(
		math.floor(values.starCapacity),
		Space.BASE_STAR_CAPACITY,
		Space.MAX_STAR_CAPACITY
	)

	local magnetInterval: number? = nil
	if values.magnetLevel > 0 then
		magnetInterval = math.max(
			Config.MIN_SPAWN_INTERVAL,
			Config.MAGNET_BASE_INTERVAL - (values.magnetLevel - 1) * Config.MAGNET_STEP
		)
	end
	if owned and owned.autoCollect then
		magnetInterval = math.min(magnetInterval or math.huge, Shop.AUTO_COLLECT_INTERVAL)
	end

	local rebirthCount, rebirthRequirement = Progression.rebirthCount(data)
	local aetherGain = Progression.aetherGain(data, values.aetherMult)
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
		rebirthCount = rebirthCount,
		rebirthPointGain = Progression.rebirthPointGain(rebirthCount, values.shardMult),
		rebirthRequirement = rebirthRequirement,
		ascensionMultiplier = ascensionMultiplier,
		nextAscensionMultiplier = Progression.ascensionMultiplier(
			math.min(maxCount, lifetimeAscensions + 1)
		),
		canAscend = data.ascensions < maxCount
			and BigNum.gte(data.essenceThisAscension, ascendRequirement),
		ascendRequirement = ascendRequirement,
		aetherGain = aetherGain,
		canTranscend = not BigNum.isZero(aetherGain),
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
		multipliers = (values :: unknown) :: { [Types.StatId]: number },
		space = spaceStats(values, data.galaxy.stage),
		auraPower = Progression.auraPower(data.currencies[ESSENCE], values.auraPower),
	}
end

return Stats
