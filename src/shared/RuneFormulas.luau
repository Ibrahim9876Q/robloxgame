--!strict
local Config = require(script.Parent.Config)
local Runes = require(script.Parent.Config.Runes)
local Types = require(script.Parent.Types)

export type AltarStats = {
	rps: number,
	luck: number,
	bulk: number,
	speed: number,
	interval: number,
}

export type RuneOdds = { id: string, probability: number }

local RuneFormulas = {}
local pools: { [Types.RuneAltarId]: { Types.RuneDef } } = {}
local milestones: { [Types.RuneAltarId]: { Types.RuneMilestoneDef } } = {}
local hiddenAt: { [Types.RuneAltarId]: { [string]: number } } = {}
local LUCK: Types.StatId = "runeLuck"
local BULK: Types.StatId = "runeBulk"
local SPEED: Types.StatId = "runeSpeed"
local runesWithSettings = (Runes :: unknown) :: Runes.RuneList
local BASE_PROBABILITY_SHARE = getmetatable(runesWithSettings).BaseProbabilityShare

for _, altar in Config.RuneAltars do
	pools[altar.id] = {}
	milestones[altar.id] = {}
	hiddenAt[altar.id] = {}
end
for _, rune in Config.Runes do
	table.insert(pools[rune.altar], rune)
	hiddenAt[rune.altar][rune.id] = 0
end
for _, def in Config.RuneMilestones do
	if def.kind == "unlockRune" and def.runeId then
		hiddenAt[def.altar][def.runeId] = def.opened
	end
end
for _, pool in pools do
	table.sort(pool, function(a, b)
		return if a.chance == b.chance then a.order > b.order else a.chance > b.chance
	end)
end

function RuneFormulas.isAltarStat(stat: Types.StatId): boolean
	return stat == LUCK or stat == BULK or stat == SPEED
end

for _, def in Config.RuneMilestones do
	if def.stat and RuneFormulas.isAltarStat(def.stat) then
		table.insert(milestones[def.altar], def)
	end
end

local function uncapped(boost: Types.RuneBoost, count: number): number
	local bonus = boost.perStack * math.sqrt(math.max(0, count))
	return if boost.kind == "add" then math.floor(bonus) else 1 + bonus
end

function RuneFormulas.runeBoost(_def: Types.RuneDef, boost: Types.RuneBoost, count: number): number
	return math.min(boost.cap, uncapped(boost, count))
end

function RuneFormulas.runeBoostCapped(
	_def: Types.RuneDef,
	boost: Types.RuneBoost,
	count: number
): boolean
	return uncapped(boost, count) >= boost.cap
end

function RuneFormulas.runeCapCount(def: Types.RuneDef): number
	local needed = 0
	for _, boost in def.boosts do
		local bonus = if boost.kind == "add" then math.ceil(boost.cap) else boost.cap - 1
		local count = math.ceil((math.max(0, bonus) / boost.perStack) ^ 2)
		-- Use the same calculation as the live boost at floating-point boundaries.
		if count > 0 and RuneFormulas.runeBoostCapped(def, boost, count - 1) then
			count -= 1
		elseif not RuneFormulas.runeBoostCapped(def, boost, count) then
			count += 1
		end
		needed = math.max(needed, count)
	end
	return needed
end

function RuneFormulas.runeUnlocked(
	altarId: Types.RuneAltarId,
	runeId: string,
	opened: number
): boolean
	local requirement = hiddenAt[altarId][runeId]
	return requirement ~= nil and opened >= requirement
end

function RuneFormulas.rollProbabilities(
	altarId: Types.RuneAltarId,
	luck: number,
	opened: number
): { RuneOdds }
	local pool = pools[altarId]
	local odds: { RuneOdds } = table.create(#pool)
	local baselineRemaining, luckyRemaining = 1, 1
	for index = 1, #pool - 1 do
		local def = pool[index]
		if RuneFormulas.runeUnlocked(altarId, def.id, opened) then
			local baseline = baselineRemaining / def.chance
			local lucky = luckyRemaining * math.clamp(luck / def.chance, 0, 1)
			table.insert(
				odds,
				{ id = def.id, probability = lucky + (baseline - lucky) * BASE_PROBABILITY_SHARE }
			)
			baselineRemaining -= baseline
			luckyRemaining -= lucky
		end
	end
	table.insert(odds, {
		id = pool[#pool].id,
		probability = luckyRemaining
			+ (baselineRemaining - luckyRemaining) * BASE_PROBABILITY_SHARE,
	})
	return odds
end

function RuneFormulas.pickRune(odds: { RuneOdds }, sample: number): string
	for index = 1, #odds - 1 do
		local outcome = odds[index]
		if sample < outcome.probability then
			return outcome.id
		end
		sample -= outcome.probability
	end
	return odds[#odds].id
end

function RuneFormulas.rollRune(
	altarId: Types.RuneAltarId,
	luck: number,
	rng: Random,
	opened: number?
): string
	return RuneFormulas.pickRune(
		RuneFormulas.rollProbabilities(altarId, luck, opened or 0),
		rng:NextNumber()
	)
end

function RuneFormulas.altarStats(
	data: Types.PlayerData,
	altarId: Types.RuneAltarId,
	base: { [Types.StatId]: number }
): AltarStats
	local progress = data.runeAltars[altarId]
	local opened = if progress then progress.opened else 0
	local luck, bulk, speed = base[LUCK], base[BULK], base[SPEED]
	for _, def in milestones[altarId] do
		if opened >= def.opened then
			if def.stat == "runeLuck" then
				luck = if def.kind == "mult" then luck * def.amount else luck + def.amount
			elseif def.stat == "runeBulk" then
				bulk = if def.kind == "mult" then bulk * def.amount else bulk + def.amount
			elseif def.stat == "runeSpeed" then
				speed = if def.kind == "mult" then speed * def.amount else speed + def.amount
			end
		end
	end
	bulk = math.max(Config.BASE_RUNE_BULK, math.floor(bulk))
	local interval = math.max(Config.MIN_RUNE_INTERVAL, Config.BASE_RUNE_INTERVAL / speed)
	return { rps = bulk / interval, luck = luck, bulk = bulk, speed = speed, interval = interval }
end

return RuneFormulas
