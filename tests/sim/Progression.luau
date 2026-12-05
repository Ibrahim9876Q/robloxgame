--!strict
-- Run from the repo root: lune run tests/sim/Progression [seed] [samples] [hours] [transcendences]
local process = require("@lune/process")
local Types = require("../../src/shared/Types")
local Modules = require("../SharedModules")
local Cosmos = require("./SpaceProgression")
local Economy = require("./PrestigeProgression")

type Rng = {
	NextNumber: (Rng) -> number,
	NextInteger: (Rng, number, number) -> number,
}
type Event = { minutes: number, text: string }
type Report = { events: { Event }, times: { [string]: number }, purchases: { [string]: number } }

local C, B, S = Modules.Config, Modules.BigNum, Modules.Stats
local F = Modules.Formulas
local rollRune = (F.rollRune :: unknown) :: (Types.RuneAltarId, number, Rng, number) -> string
local rollTitle = (F.rollTitle :: unknown) :: (number, Rng) -> string

local COMBO_UPTIME = 0.60
local TYPICAL_COMBO_MIN = 30
local TYPICAL_COMBO_MAX = 150
local RUNE_PAD_SHARE = 0.20
local ENERGY_PAD_SHARE = 0.15
local HOURS = tonumber(process.args[3]) or 40
local LIMIT_SECONDS = math.floor(HOURS * 3600)
local RARE_CHANCE = 1000
local TRANSCEND_TARGET = tonumber(process.args[4]) or 1
local ASCENSION_TARGETS = C.TRANSCEND_MIN_ASCENSIONS
local STARTER_REBIRTH_TARGETS = { 1, 10, 40 }
local ESSENCE: Types.CurrencyId = "essence"
local ENERGY: Types.CurrencyId = "energy"
local DUST: Types.CurrencyId = "runeDust"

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

local titles: { [string]: Types.TitleDef } = {}
local runes: { [string]: Types.RuneDef } = {}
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
	local function nextValue(): number
		value = value * 48271 % 2147483647
		return value
	end
	return {
		NextNumber = function(): number
			return nextValue() / 2147483647
		end,
		NextInteger = function(_self: Rng, min: number, max: number): number
			local range = max - min + 1
			local limit = 2147483646 - 2147483646 % range
			local sample = nextValue() - 1
			while sample >= limit do
				sample = nextValue() - 1
			end
			return min + sample % range
		end,
	}
end

local function simulate(seed: number): Report
	local data = Modules.ProfileSchema.new(0)
	local cosmosClock = Cosmos.newClock()
	local report: Report = { events = {}, times = {}, purchases = {} }
	local runeRng, titleRng = random(seed), random(seed + 104729)
	local lastTitleRoll = -math.huge
	local runeCharges: { [Types.RuneAltarId]: number } = {}
	local runePadSeconds = 0
	local comboPickups = 0
	local rebirthedAtGoal = false
	local function log(seconds: number, key: string, label: string)
		report.times[key] = report.times[key] or seconds / 60
		table.insert(report.events, { minutes = seconds / 60, text = label })
	end
	local function unlocks(seconds: number)
		for _, zone in C.Zones do
			local _, _, met = F.requirementProgress(data, zone.requirement)
			if met then
				data.zones[zone.id] = true
			end
			if data.zones[zone.id] and not report.times[zone.id] then
				log(seconds, zone.id, zone.name)
				local key = `floor_{zone.floor}`
				if not report.times[key] then
					log(seconds, key, `Floor {zone.floor} first activity: {zone.name}`)
				end
			end
		end
		for _, altar in C.RuneAltars do
			local key = `altar_{altar.id}`
			if not report.times[key] and F.altarUnlocked(data, altar.id) then
				log(seconds, key, `Altar unlocked: {altar.name}`)
			end
		end
		for _, class in C.Classes do
			if not data.classes[class.id] then
				local _, _, met = F.requirementProgress(data, class.requirement)
				if met then
					data.classes[class.id] = true
					log(seconds, `class_{class.id}`, `Class unlocked: {class.name}`)
				end
			end
		end
	end

	unlocks(0)
	for seconds = 1, LIMIT_SECONDS do
		local stats = S.compute(data)
		local fieldMultiplier = 1
		for _, field in C.Fields do
			if data.zones[field.zone] then
				fieldMultiplier = math.max(fieldMultiplier, field.valueMult)
			end
		end
		local runeTime = RUNE_PAD_SHARE
		local energyTime = if data.zones.storm_spire then ENERGY_PAD_SHARE else 0
		local fieldTime = 1 - runeTime - energyTime - Cosmos.earn(data, stats.space, cosmosClock)
		local earningMultiplier = fieldMultiplier * comboMultipliers[math.floor(comboPickups)]
		local rate, pickups = Economy.essenceRate(stats, earningMultiplier, fieldTime)
		comboPickups = math.min(TYPICAL_COMBO_MAX, comboPickups + pickups)
		data.currencies[ESSENCE] = B.add(data.currencies[ESSENCE], rate)
		data.essenceThisAscension = B.add(data.essenceThisAscension, rate)
		data.essenceLifetime = B.add(data.essenceLifetime, rate)
		if energyTime > 0 then
			data.currencies[ENERGY] =
				B.add(data.currencies[ENERGY], B.mulNum(stats.energyPerSecond, energyTime))
		end
		runePadSeconds += runeTime
		local eligible: { Types.RuneAltarId } = {}
		for _, altar in C.RuneAltars do
			if F.altarUnlocked(data, altar.id) then
				table.insert(eligible, altar.id)
			end
		end
		-- Spend half of rune time at the newest altar and rotate through earlier pools.
		local newest = #eligible
		local altar = if newest == 1 or seconds % 2 == 0
			then eligible[newest]
			else eligible[math.floor(seconds / 2) % (newest - 1) + 1]
		local altarStats = F.altarStats(data, altar, stats)
		local progress = data.runeAltars[altar] or { opened = 0, seconds = 0 }
		data.runeAltars[altar] = progress
		progress.seconds += runeTime
		local charge = (runeCharges[altar] or 0) + runeTime / altarStats.interval
		local opened = math.floor(charge) * altarStats.bulk
		runeCharges[altar] = charge % 1
		for _ = 1, opened do
			local id = rollRune(altar, altarStats.luck, runeRng, progress.opened)
			data.runes[id] = (data.runes[id] or 0) + 1
			local rune = runes[id]
			if rune.chance >= RARE_CHANCE and not report.times.rare_rune then
				report.times.rare_rune_altar = runePadSeconds / 60
				log(seconds, "rare_rune", `First 1-in-1,000+ rune: {rune.name}`)
			end
		end
		progress.opened += opened
		data.runesOpenedTotal += opened
		if opened > 0 then
			data.currencies[DUST] = B.add(data.currencies[DUST], B.new(opened * stats.runeDustMult))
		end
		if data.zones.aura_shrine and seconds - lastTitleRoll >= stats.titleRollCooldown then
			lastTitleRoll = seconds
			local id = rollTitle(stats.titleLuck, titleRng)
			local title = titles[id]
			data.bestTitleRank = math.max(data.bestTitleRank, F.titleRank(id))
			data.titleRolls += 1
			data.titles[id] = (data.titles[id] or 0) + 1
			if title.chance >= titles.emberheart.chance and not report.times.emberheart then
				log(seconds, "emberheart", `First Emberheart-class title: {title.name}`)
			end
			if title.chance >= RARE_CHANCE and not report.times.rare_title then
				log(seconds, "rare_title", `First 1-in-1,000+ title: {title.name}`)
			end
		end

		local function logNow(key: string, label: string)
			log(seconds, key, label)
		end
		-- The simulated player buys trees and visits the core in batches.
		if data.zones.starfall_isle and not report.times.galaxy_1 then
			logNow("galaxy_1", C.Space.GALAXY_STAGES[1].name)
		end
		if seconds % 12 == 0 then
			Cosmos.buy(data, report.purchases)
		end
		if seconds % 60 == 0 then
			Cosmos.feed(data, S.compute(data).space, logNow)
		end
		unlocks(seconds)
		data.classId = if data.transcendences >= 2 and data.classes.celestial
			then "celestial"
			elseif data.classes.demon then "demon"
			else "wanderer"
		if report.times.galaxy_max and data.transcendences >= TRANSCEND_TARGET then
			break
		end

		stats = S.compute(data)
		if data.zones.rift and stats.canTranscend and data.transcendences < TRANSCEND_TARGET then
			log(
				seconds,
				`transcendence_{data.transcendences + 1}`,
				`Transcendence {data.transcendences + 1} (+{B.format(stats.aetherGain)} Aether)`
			)
			Economy.reset(data, stats, true)
			rebirthedAtGoal = false
			unlocks(seconds)
			comboPickups = 0
			log(seconds, "tier_reset", `Essence tier: {C.EssenceTiers[1].name}`)
		else
			local horizon, ascend = Economy.progressTargets(data, stats, rate)
			local starterRebirth = false
			local projectCount = data.rebirths + stats.rebirthCount
			if data.ascensions == 0 and data.transcendences == 0 then
				for _, target in STARTER_REBIRTH_TARGETS do
					if data.rebirths < target and projectCount >= target then
						starterRebirth = true
						break
					end
				end
			end
			if stats.rebirthCount > 0 and (starterRebirth or (ascend and not rebirthedAtGoal)) then
				local key = if data.rebirthsLifetime == 0
					then "first_rebirth"
					else `rebirth_{data.rebirthsLifetime}`
				F.applyRebirth(data, stats.rebirthCount, stats.rebirthPointGain)
				rebirthedAtGoal = ascend
				comboPickups = 0
				log(
					seconds,
					key,
					`Rebirth x{B.format(stats.rebirthCount)} (+{B.format(stats.rebirthPointGain)} Points)`
				)
			elseif ascend and data.transcendences < TRANSCEND_TARGET then
				log(
					seconds,
					`ascension_{data.ascensions + 1}`,
					`Ascension {data.ascensions + 1} (x{B.format(stats.nextAscensionMultiplier)} lifetime Essence)`
				)
				Economy.reset(data, stats, false)
				rebirthedAtGoal = false
				unlocks(seconds)
				comboPickups = 0
				local tier = S.compute(data).essenceTier
				if tier ~= stats.essenceTier then
					log(seconds, `tier_{tier}`, `Essence tier: {C.EssenceTiers[tier].name}`)
				end
			else
				Economy.buy(
					data,
					stats,
					report.purchases,
					Economy.essenceRate(stats, earningMultiplier, fieldTime),
					earningMultiplier,
					fieldTime,
					if data.transcendences >= TRANSCEND_TARGET
						then Economy.maxPaybackSeconds
						else horizon
				)
			end
		end
	end
	return report
end

local seed = tonumber(process.args[1]) or 1
local samples = tonumber(process.args[2]) or 1
assert(HOURS > 0 and HOURS < math.huge, "Use a positive, finite hour limit")
assert(TRANSCEND_TARGET >= 1 and TRANSCEND_TARGET % 1 == 0, "Use a positive integer era count")
assert(seed % 1 == 0 and seed > 0 and seed + samples < 2147378918, "Use a positive integer seed")
assert(
	samples % 1 == 0 and samples >= 1 and samples <= 50,
	"Sample count must be an integer from 1 to 50"
)
local reports: { Report } = {}
print(
	"Engaged solo player | 70% base Essence harvest + magnet | 60% combo uptime | 20% rune altar and 15% energy pad when unlocked"
)
print(
	"Space visits take 25% of time for stars and 3–6% per additional unlocked island, with a visit to the Galaxy Core each minute."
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
do
	print(`\nPacing across {samples} seeds (median, range, reached)`)
	local keys = { "first_rebirth" }
	for ascension = 1, ASCENSION_TARGETS do
		table.insert(keys, `ascension_{ascension}`)
	end
	for transcendence = 1, TRANSCEND_TARGET do
		table.insert(keys, `transcendence_{transcendence}`)
	end
	for floor = 1, 3 do
		table.insert(keys, `floor_{floor}`)
	end
	for _, altar in C.RuneAltars do
		table.insert(keys, `altar_{altar.id}`)
	end
	for _, zone in C.Zones do
		table.insert(keys, zone.id)
	end
	table.insert(keys, "galaxy_max")
	for _, key in keys do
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
					"%-17s %7.2f min  %7.2f to %7.2f min  %d/%d",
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

print("\nTree progress in the timeline run")
for _, def in C.Trees do
	local bought = reports[1].purchases[def.id]
	if bought then
		print(`{def.id}: {bought}/{def.maxLevel}`)
	end
end
if process.args[3] then
	return
end
for _, report in reports do
	for ascension = 1, ASCENSION_TARGETS do
		assert(report.times[`ascension_{ascension}`], `Unreached ascension: {ascension}`)
	end
	for transcendence = 1, TRANSCEND_TARGET do
		assert(
			report.times[`transcendence_{transcendence}`],
			`Unreached transcendence: {transcendence}`
		)
	end
	for _, altar in C.RuneAltars do
		local req = altar.requirement
		if req.kind ~= "transcendences" or req.amount <= TRANSCEND_TARGET then
			assert(report.times[`altar_{altar.id}`], `Unreached altar: {altar.id}`)
		end
	end
	for _, zone in C.Zones do
		local req = zone.requirement
		if zone.island and (req.kind ~= "transcendences" or req.amount <= TRANSCEND_TARGET) then
			assert(report.times[zone.id], `Unreached island: {zone.id}`)
		end
	end
	for stage in C.Space.GALAXY_STAGES do
		assert(report.times[`galaxy_{stage}`], `Unreached galaxy stage: {stage}`)
	end
	assert(report.times.galaxy_max, "The final galaxy stage did not reach max level")
end
