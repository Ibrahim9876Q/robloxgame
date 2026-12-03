--!strict
-- Run from the repo root. An optional second argument count samples consecutive seeds.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local Color3 = require("@lune/roblox").Color3
local Types = require("../../src/shared/Types")

type Config = typeof(require("../../src/shared/Config/init"))
type BigNum = Types.BigNum
type Data = Types.PlayerData
type Stats = Types.DerivedStats
type Upgrade = Types.UpgradeDef
type Zone = Types.ZoneDef
type Rng = { NextNumber: (Rng) -> number }
type Event = { minutes: number, text: string }
type Report = { events: { Event }, times: { [string]: number }, purchases: { [string]: number } }

local function load(path: string, scriptTree: { [string]: unknown }): unknown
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

local configTree: { [string]: unknown } = { Parent = { Types = Types } }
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
	configTree[name] = load("Config/" .. name, { Parent = { Parent = { Types = Types } } })
end
local C = load("Config/init", configTree) :: Config
local B =
	load("Util/BigNum", { Parent = { Parent = { Types = Types } } }) :: typeof(require("../../src/shared/Util/BigNum"))
local moduleTree: { [string]: unknown } = { Types = Types, Config = C, Util = { BigNum = B } }
local F = load("Formulas", { Parent = moduleTree }) :: {
	upgradeCost: (Upgrade, number) -> BigNum,
	rollRune: (number, Rng) -> string,
	rollTitle: (number, Rng) -> string,
}
moduleTree.Formulas = F
local S = load("Stats", { Parent = moduleTree }) :: { compute: (Data) -> Stats }

local FIELD_HARVEST_SHARE = 0.70
local COMBO_UPTIME = 0.60
local TYPICAL_COMBO_MIN = 30
local TYPICAL_COMBO_MAX = 150
local RUNE_PAD_SHARE = 0.20
local ENERGY_PAD_SHARE = 0.15
local SWEEP_SECONDS = 4
local MAX_PAYBACK_SECONDS = 360
local LIMIT_SECONDS = 6 * 3600
local RARE_CHANCE = 1000
local ESSENCE: Types.CurrencyId = "essence"
local SHARDS: Types.CurrencyId = "shards"
local ENERGY: Types.CurrencyId = "energy"
local DUST: Types.CurrencyId = "runeDust"
local AETHER: Types.CurrencyId = "aether"
local SHARD_MULT: Types.StatId = "shardMult"
local AETHER_MULT: Types.StatId = "aetherMult"

-- Use a uniform spread of active streaks, limited by pickups since the last reset.
local comboMultipliers: { [number]: number } = {}
local comboSum = 0
for count = 0, TYPICAL_COMBO_MAX do
	local multiplier = math.min(C.COMBO_MAX_MULT, 1 + C.COMBO_MULT_PER_LOG * math.log10(1 + count))
	comboSum += if count >= TYPICAL_COMBO_MIN then multiplier else 0
	local average = if count >= TYPICAL_COMBO_MIN
		then comboSum / (count - TYPICAL_COMBO_MIN + 1)
		else multiplier
	comboMultipliers[count] = 1 + COMBO_UPTIME * (average - 1)
end

local zones: { [string]: Zone } = {}
local titles: { [string]: Types.TitleDef } = {}
local runes: { [string]: Types.RuneDef } = {}
for _, def in C.Zones do
	zones[def.id] = def
end
for _, def in C.Titles do
	titles[def.id] = def
end
for _, def in C.Runes do
	runes[def.id] = def
end

local function random(seed: number): Rng
	local value = seed
	-- Warm up the generator so nearby seeds do not start with nearly identical draws.
	for _ = 1, 4 do
		value = value * 48271 % 2147483647
	end
	return {
		NextNumber = function(_self: Rng): number
			value = value * 48271 % 2147483647
			return value / 2147483647
		end,
	}
end

local function makeProfile(): Data
	return {
		schemaVersion = C.SCHEMA_VERSION,
		currencies = {
			essence = B.zero(),
			shards = B.zero(),
			runeDust = B.zero(),
			energy = B.zero(),
			aether = B.zero(),
		},
		essenceThisAscension = B.zero(),
		essenceLifetime = B.zero(),
		upgrades = {},
		ascensions = 0,
		transcendences = 0,
		zones = { pale_hollow = true },
		runes = {},
		runesOpenedTotal = 0,
		titles = {},
		titleRolls = 0,
		settings = {
			autoRoll = true,
			reducedEffects = false,
			hideOtherAuras = false,
			autoAscend = false,
		},
		lastOnline = 0,
		playTime = 0,
	}
end

local function essenceRate(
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

local function progressTargets(data: Data, stats: Stats, rate: BigNum): (number, boolean)
	local untilGate = math.huge
	for _, zone in C.Zones do
		if
			not data.zones[zone.id]
			and zone.currency == ESSENCE
			and data.ascensions >= zone.ascensionsRequired
		then
			untilGate =
				math.min(untilGate, timeTo(B.new(zone.cost), data.currencies[ESSENCE], rate))
		end
	end
	if data.ascensions >= C.TRANSCEND_MIN_ASCENSIONS then
		-- Once qualified by Ascension count, bank progress toward the first Transcendence.
		local untilRequirement =
			timeTo(B.new(C.TRANSCEND_ESSENCE_REQUIREMENT), data.essenceThisAscension, rate)
		if untilRequirement == 0 then
			return math.min(MAX_PAYBACK_SECONDS, untilGate), false
		end
		return math.min(MAX_PAYBACK_SECONDS, untilGate, untilRequirement), false
	end
	local shardTarget = if data.ascensions == 0 then math.max(1, zones.storm_spire.cost) else 2
	local baseNeeded = math.ceil(shardTarget / stats.multipliers[SHARD_MULT])
	local essenceTarget = math.max(
		C.ASCEND_REQUIREMENT,
		C.ASCEND_SHARD_DIVISOR * baseNeeded ^ (1 / C.ASCEND_SHARD_EXPONENT)
	)
	local untilAscend = timeTo(B.new(essenceTarget), data.essenceThisAscension, rate)
	-- Finish a nearby gate before discarding the Essence balance.
	if untilGate <= math.min(MAX_PAYBACK_SECONDS, untilAscend + 120) then
		return math.min(MAX_PAYBACK_SECONDS, untilGate), false
	end
	local ascend = stats.canAscend and B.gte(stats.shardGain, B.new(shardTarget))
	return math.min(MAX_PAYBACK_SECONDS, untilGate, untilAscend), ascend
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

local function buy(
	data: Data,
	stats: Stats,
	report: Report,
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
		local nextRate = essenceRate(nextStats, fieldMultiplier, fieldTime)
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
			report.purchases[id] = (report.purchases[id] or 0) + 1
		end
	end
end

local function reset(data: Data, stats: Stats, transcend: boolean)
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

local function simulate(seed: number): Report
	local data = makeProfile()
	local report: Report = { events = {}, times = {}, purchases = {} }
	local runeRng, titleRng = random(seed), random(seed + 104729)
	local lastTitleRoll = -math.huge
	local runeCharge, runePadSeconds = 0, 0
	local comboPickups = 0
	local function log(seconds: number, key: string, label: string)
		report.times[key] = report.times[key] or seconds / 60
		table.insert(report.events, { minutes = seconds / 60, text = label })
	end
	log(0, "pale_hollow", "The Pale Hollow")
	for seconds = 1, LIMIT_SECONDS do
		local stats = S.compute(data)
		local fieldMultiplier = 1
		for _, field in C.Fields do
			if data.zones[field.zone] then
				fieldMultiplier = math.max(fieldMultiplier, field.valueMult)
			end
		end
		local runeTime = if data.zones.rune_sanctum then RUNE_PAD_SHARE else 0
		local energyTime = if data.zones.storm_spire then ENERGY_PAD_SHARE else 0
		local fieldTime = 1 - runeTime - energyTime
		local earningMultiplier = fieldMultiplier * comboMultipliers[math.floor(comboPickups)]
		local rate, pickups = essenceRate(stats, earningMultiplier, fieldTime)
		comboPickups = math.min(TYPICAL_COMBO_MAX, comboPickups + pickups)
		data.currencies[ESSENCE] = B.add(data.currencies[ESSENCE], rate)
		data.essenceThisAscension = B.add(data.essenceThisAscension, rate)
		data.essenceLifetime = B.add(data.essenceLifetime, rate)
		if energyTime > 0 then
			data.currencies[ENERGY] =
				B.add(data.currencies[ENERGY], B.mulNum(stats.energyPerSecond, energyTime))
		end
		runePadSeconds += runeTime
		runeCharge += runeTime / stats.runeInterval
		local opened = math.floor(runeCharge) * stats.runeBulk
		runeCharge %= 1
		if opened > 0 then
			for _ = 1, opened do
				local id = F.rollRune(stats.runeLuck, runeRng)
				data.runes[id] = (data.runes[id] or 0) + 1
				local rune = runes[id]
				if rune.chance >= RARE_CHANCE and not report.times.rare_rune then
					report.times.rare_rune_altar = runePadSeconds / 60
					log(
						seconds,
						"rare_rune",
						`First 1-in-1,000+ rune: {rune.name} after {string.format(
							"%.1f",
							runePadSeconds / 60
						)}m on the altar`
					)
				end
			end
			data.runesOpenedTotal += opened
			data.currencies[DUST] = B.add(data.currencies[DUST], B.new(opened * stats.runeDustMult))
		end
		if data.zones.aura_shrine and seconds - lastTitleRoll >= stats.titleRollCooldown then
			lastTitleRoll = seconds
			local id = F.rollTitle(stats.titleLuck, titleRng)
			local title = titles[id]
			local equippedId = data.equippedTitle
			if not equippedId or title.chance > titles[equippedId].chance then
				data.equippedTitle = id
			end
			data.titleRolls += 1
			data.titles[id] = (data.titles[id] or 0) + 1
			if title.chance >= titles.emberheart.chance and not report.times.emberheart then
				log(seconds, "emberheart", `First Emberheart-class title: {title.name}`)
			end
			if title.chance >= RARE_CHANCE and not report.times.rare_title then
				log(seconds, "rare_title", `First 1-in-1,000+ title: {title.name}`)
			end
		end
		for _, zone in C.Zones do
			if not data.zones[zone.id] and data.ascensions >= zone.ascensionsRequired then
				local cost = B.new(zone.cost)
				if B.gte(data.currencies[zone.currency], cost) then
					data.currencies[zone.currency] = B.sub(data.currencies[zone.currency], cost)
					data.zones[zone.id] = true
					log(seconds, zone.id, zone.name)
				end
			end
		end
		if data.zones.astral_field then
			break
		end

		stats = S.compute(data)
		if data.zones.rift and stats.canTranscend then
			log(
				seconds,
				"transcendence",
				`Transcendence {data.transcendences + 1} (+{B.format(stats.aetherGain)} Aether)`
			)
			reset(data, stats, true)
			comboPickups = 0
			log(seconds, "tier_reset", `Essence tier: {C.EssenceTiers[1].name}`)
		else
			local horizon, ascend = progressTargets(data, stats, rate)
			if ascend then
				log(
					seconds,
					`ascension_{data.ascensions + 1}`,
					`Ascension {data.ascensions + 1} (+{B.format(stats.shardGain)} Shards)`
				)
				reset(data, stats, false)
				comboPickups = 0
				local tier = S.compute(data).essenceTier
				if tier ~= stats.essenceTier then
					log(seconds, `tier_{tier}`, `Essence tier: {C.EssenceTiers[tier].name}`)
				end
			else
				buy(
					data,
					stats,
					report,
					essenceRate(stats, earningMultiplier, fieldTime),
					earningMultiplier,
					fieldTime,
					horizon
				)
			end
		end
	end
	return report
end

local seed = tonumber(process.args[1]) or 1
local samples = tonumber(process.args[2]) or 1
assert(seed % 1 == 0 and seed > 0 and seed + samples < 2147378918, "Use a positive integer seed")
assert(
	samples % 1 == 0 and samples >= 1 and samples <= 50,
	"Sample count must be an integer from 1 to 50"
)
local reports: { Report } = {}
print(
	"Engaged solo player | 70% base harvest + magnet | 60% combo uptime (30–150) | 20% altar and 15% energy when unlocked"
)
for offset = 0, samples - 1 do
	local report = simulate(seed + offset)
	table.insert(reports, report)
	if offset == 0 then
		print(`\nTimeline (seed {seed})`)
		for _, event in report.events do
			print(string.format("%7.2f min  %s", event.minutes, event.text))
		end
	end
end
if samples > 1 then
	print(`\nPacing across {samples} seeds (median, range, reached)`)
	for _, key in
		{
			"rune_sanctum",
			"aura_shrine",
			"emberheart",
			"rare_rune",
			"rare_rune_altar",
			"ascension_1",
			"storm_spire",
			"twilight_field",
			"rare_title",
			"rift",
			"transcendence",
			"astral_field",
		}
	do
		local times = {}
		for _, report in reports do
			local time = report.times[key]
			if time then
				table.insert(times, time)
			end
		end
		table.sort(times)
		if #times > 0 then
			local midpoint = (#times + 1) / 2
			local median = (times[math.floor(midpoint)] + times[math.ceil(midpoint)]) / 2
			print(
				string.format(
					"%-17s %7.2f min  %7.2f–%7.2f min  %d/%d",
					key,
					median,
					times[1],
					times[#times],
					#times,
					samples
				)
			)
		else
			print(`{key}: 0/{samples} reached within {LIMIT_SECONDS / 3600}h`)
		end
	end
end
print("\nUpgrade levels bought in the timeline run")
for _, def in C.Upgrades do
	print(`{def.id}: {reports[1].purchases[def.id] or 0}`)
end
