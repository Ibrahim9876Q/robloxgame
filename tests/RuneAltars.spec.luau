--!strict
local Modules = require("./SharedModules")
local RuneSampling = require("../src/server/Systems/RuneSampling")
local Types = require("../src/shared/Types")
local C, F = Modules.Config, Modules.Formulas
local baseShare: number = getmetatable(C.Runes).BaseProbabilityShare

local data = Modules.ProfileSchema.new(0)
local runes: { [string]: Types.RuneDef } = {}
for _, rune in C.Runes do
	assert(not runes[rune.id], `Duplicate rune: {rune.id}`)
	assert(#rune.boosts >= 1 and #rune.boosts <= 4)
	runes[rune.id] = rune
	for _, boost in rune.boosts do
		local baseline = if boost.kind == "mult" then 1 else 0
		assert(F.runeBoost(rune, boost, 0) == baseline and not F.runeBoostCapped(rune, boost, 0))
		assert(F.runeBoost(rune, boost, 1e15) == boost.cap and F.runeBoostCapped(rune, boost, 1e15))
	end
end
assert(#C.Runes == 40 and #C.RuneAltars == 5)
for _, id in
	{
		"dawn",
		"ember",
		"tide",
		"gale",
		"verdant",
		"dusk",
		"frost",
		"storm",
		"void",
		"astral",
		"primordial",
	}
do
	assert(
		runes[id].altar == "starter" or runes[id].altar == "advanced",
		`Legacy rune changed pool: {id}`
	)
end
assert(math.abs(F.runeBoost(runes.dawn, runes.dawn.boosts[1], 16) - 1.14) < 1e-12)
assert(F.runeBoost(runes.dusk, runes.dusk.boosts[2], 35) == 1)

type Rng = { NextNumber: (Rng) -> number }
local roll = (F.rollRune :: unknown) :: (Types.RuneAltarId, number, Rng, number?) -> string
local function rng(sample: number?): Rng
	return {
		NextNumber = function()
			return sample or 1
		end,
	}
end

local rarestChances = { 5e3, 1e5, 1e6, 5e7, 1e9 }
for _, altar in C.RuneAltars do
	local pool = {}
	for _, rune in C.Runes do
		if rune.altar == altar.id then
			table.insert(pool, rune)
		end
	end
	assert(#pool >= 6 and #pool <= 10)
	table.sort(pool, function(a, b)
		return a.chance < b.chance
	end)
	local count, previous, revealAt = 0, 0, 0
	local rarest, nextRare = pool[#pool], pool[#pool - 1]
	for _, def in C.RuneMilestones do
		if def.altar == altar.id then
			count += 1
			assert(def.opened > previous)
			previous = def.opened
			if def.kind == "unlockRune" then
				assert(revealAt == 0 and def.runeId == rarest.id)
				revealAt = def.opened
			end
		end
	end
	assert(count >= 5 and count <= 8 and revealAt > 0)
	assert(rarest.chance == rarestChances[altar.order])
	assert(not F.runeUnlocked(altar.id, rarest.id, revealAt - 1))
	assert(F.runeUnlocked(altar.id, rarest.id, revealAt))
	assert(roll(altar.id, 1, rng(0)) == nextRare.id)
	assert(roll(altar.id, 1, rng(0), revealAt) == rarest.id)
	assert(roll(altar.id, 1, rng(1 / rarest.chance), revealAt) == nextRare.id)
	assert(roll(altar.id, 2, rng(1.5 / rarest.chance), revealAt) == rarest.id)
	assert(roll(altar.id, 1, rng(), revealAt) == pool[1].id)

	for _, opened in { revealAt - 1, revealAt } do
		local highest = if opened == revealAt then #pool else #pool - 1
		local odds: { { id: string, probability: number } } = {}
		local baselineRemaining = 1
		for index = highest, 1, -1 do
			local rune = pool[index]
			local baseline = if index == 1
				then baselineRemaining
				else baselineRemaining / rune.chance
			local luckBonus = if index == highest then 1 - baseShare else 0
			table.insert(odds, { id = rune.id, probability = baseline * baseShare + luckBonus })
			baselineRemaining -= baseline
		end
		assert(odds[1].probability > 0.9)
		for _, luck in { 1e300, math.huge } do
			local total = 0
			for _, outcome in odds do
				assert(outcome.probability > 0)
				for _, fraction in { 0.01, 0.99 } do
					assert(
						roll(altar.id, luck, rng(total + outcome.probability * fraction), opened)
							== outcome.id
					)
				end
				total += outcome.probability
			end
			assert(math.abs(total - 1) < 1e-12)
		end

		local trials = 1e12
		local counts: { [string]: number } = {}
		RuneSampling.rollCounts(odds, counts, trials, function()
			return 0.5
		end)
		local countTotal = 0
		for _, outcome in odds do
			local amount = counts[outcome.id]
			assert(amount and amount > 0)
			countTotal += amount
		end
		assert(countTotal == trials)
	end
end

assert(F.altarUnlocked(data, "starter") and not F.altarUnlocked(data, "invalid"))
assert(not F.altarUnlocked(data, "advanced") and not F.altarUnlocked(data, "prime"))
data.ascensions = 1
assert(F.altarUnlocked(data, "advanced") and not F.altarUnlocked(data, "prime"))
data.ascensions = 5
assert(not F.altarUnlocked(data, "prime"))
data.ascensions = 6
assert(F.altarUnlocked(data, "prime") and not F.altarUnlocked(data, "ancient"))
data.transcendences = 1
assert(F.altarUnlocked(data, "ancient") and not F.altarUnlocked(data, "celestial"))
data.transcendences = 3
assert(not F.altarUnlocked(data, "celestial"))
data.transcendences = 4
assert(F.altarUnlocked(data, "celestial"))

data.runeAltars.starter = { opened = 5000, seconds = 45.75 }
local starter, advanced = F.altarStats(data, "starter"), F.altarStats(data, "advanced")
assert(starter.luck == advanced.luck * 1.15 and starter.speed == advanced.speed * 1.2)
assert(starter.bulk == math.floor((advanced.bulk + 1) * 1.25))
assert(starter.rps == starter.bulk / starter.interval)
assert(advanced.interval == C.BASE_RUNE_INTERVAL and advanced.bulk == C.BASE_RUNE_BULK)

local initial = F.rarityBoard(data)
assert(
	initial.current == nil
		and initial.next
		and initial.next.id == "wanderer"
		and initial.nextRank == 1
)
data.bestTitleRank = F.titleRank("emberheart")
local board = F.rarityBoard(data)
assert(board.current and board.current.id == "emberheart" and board.current.essenceMult > 1)
assert(
	board.next
		and board.next.chance > board.current.chance
		and board.nextRank == board.currentRank + 1
)
data.bestTitleRank = #C.Titles
local final = F.rarityBoard(data)
assert(final.current and final.next == nil and final.nextRank == nil)
assert(F.titleRank("missing") == 0)
print("RuneAltars: pools, extreme-luck odds, milestones, altar stats and title ranks passed")
