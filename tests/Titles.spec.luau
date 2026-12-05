--!strict
local Modules = require("./SharedModules")

local C, F, B = Modules.Config, Modules.Formulas, Modules.BigNum
local RADIX = 2 ^ 26
local firstUltra = 16
local rarest = C.Titles[#C.Titles]
local catalog = {
	{ "nebula_sovereign", 25_000_000 },
	{ "starfall_oracle", 50_000_000 },
	{ "event_horizon", 100_000_000 },
	{ "quasar_heart", 250_000_000 },
	{ "chrono_rift", 500_000_000 },
	{ "genesis", 1_000_000_000 },
	{ "the_absolute", 10_000_000_000 },
}

local function scripted(digits: { number }): Random
	local index = 0
	return (
		{
			NextInteger = function(_self: unknown, min: number, max: number): number
				assert(min == 0 and max == RADIX - 1)
				index += 1
				return digits[index] or max
			end,
		} :: unknown
	) :: Random
end

-- Select two consecutive grid samples on opposite sides of the base-luck threshold.
local function aroundBoundary(rank: number, luck: number, offset: number): string
	local target = C.Titles[rank]
	local draws: { number } = table.create(#C.Titles - rank, RADIX - 1)
	local sample = math.floor((luck / target.chance) * RADIX ^ 2) + offset
	table.insert(draws, math.floor(sample / RADIX))
	table.insert(draws, sample % RADIX)
	return F.rollTitle(luck, scripted(draws))
end

assert(#C.Titles == 22)
for rank, def in C.Titles do
	assert(F.titleRank(def.id) == rank and def.order == rank)
	if rank > 1 then
		local prev = C.Titles[rank - 1]
		assert(def.chance > prev.chance and def.essenceMult > prev.essenceMult)
	end
	if rank >= firstUltra then
		local expected = catalog[rank - firstUltra + 1]
		assert(def.id == expected[1] and def.chance == expected[2])
		assert(aroundBoundary(rank, 1, -1) == def.id, `Base odds below boundary: {def.id}`)
		assert(aroundBoundary(rank, 1, 1) ~= def.id, `Base odds above boundary: {def.id}`)
	end
end
-- An exact dyadic threshold terminates after the matching digits and is a miss.
assert(F.rollTitle(rarest.chance / 2 ^ 36, scripted({ 0, 2 ^ 16 })) ~= rarest.id)
assert(F.rollTitle(rarest.chance / 2 ^ 36, scripted({ 0, 2 ^ 16 - 1 })) == rarest.id)
assert(F.rollTitle(1, scripted({})) == "wanderer")
assert(F.rollTitle(0 / 0, scripted({ 0 })) == "wanderer")
assert(F.rollTitle(-1, scripted({ 0 })) == "wanderer")
assert(F.rollTitle(10_000_000, scripted({})) == "primordial", "Legacy guarantees use raw luck")
assert(
	F.rollTitle(math.huge, scripted({})) == "primordial",
	"Infinite raw luck caps on the new band"
)

local knee, limit = C.ULTRA_RARE_TITLE_LUCK_KNEE, C.ULTRA_RARE_TITLE_LUCK_LIMIT
assert(F.ultraRareTitleLuck(1) == 1 and F.ultraRareTitleLuck(knee) == knee)
local last = knee
for _, raw in { knee + 1, 50_000, 100_000, 500_000, 1e6, 1e8, 1e10 } do
	local effective = F.ultraRareTitleLuck(raw)
	assert(effective > last and effective <= raw and effective < limit)
	last = effective
end
assert(F.ultraRareTitleLuck(math.huge) == limit)

local late = Modules.ProfileSchema.new(0)
late.transcendences = 3
late.classes.prism = true
late.classId = "prism"
late.upgrades = { en_luck = 15, tr_luck = 10 }
late.runes = {
	dusk = 2500,
	primordial = 100,
	night_glass = 1200,
	pulsar_echo = 150,
	aphelion = 20,
	prismwake = 100,
}
late.runeAltars.prime = { opened = 200_000, seconds = 0 }
late.titleRolls = 5000
for _, def in Modules.Achievements.Definitions do
	if def.id == "titlesRolled" then
		late.achievements.titlesRolled =
			F.achievementLevel(def, F.achievementProgress(late, def.id), 0)
		break
	end
end
local lateStats = Modules.Stats.compute(late, 0)
local lateLuck = F.ultraRareTitleLuck(lateStats.titleLuck)
local absoluteChance = lateLuck / rarest.chance
local genesisChance = (1 - absoluteChance) * lateLuck / C.Titles[21].chance
local genesisHours = lateStats.titleRollCooldown / genesisChance / 3600
local absoluteHours = lateStats.titleRollCooldown / absoluteChance / 3600
assert(genesisHours > 10, "A veteran build should still have a long hunt for Genesis")
assert(absoluteHours > 8 * genesisHours, "Late builds should preserve the top rarity gap")

-- Lune has no Roblox Random constructor. Its seeded integer RNG implements
-- the same NextInteger contract through this adapter.
math.randomseed(138_922)
local random = (
	{
		NextInteger = function(_self: unknown, min: number, max: number): number
			return math.random(min, max)
		end,
	} :: unknown
) :: Random
local sampleSize = 5_000_000
local rawLuck = 1e9
local effective = F.ultraRareTitleLuck(rawLuck)
local counts: { [string]: number } = {}
for _ = 1, sampleSize do
	local id = F.rollTitle(rawLuck, random)
	counts[id] = (counts[id] or 0) + 1
end
local unclaimed = 1
for rank = #C.Titles, firstUltra, -1 do
	local def = C.Titles[rank]
	local trialChance = effective / def.chance
	local probability = unclaimed * trialChance
	local expected = sampleSize * probability
	local sigma = math.sqrt(sampleSize * probability * (1 - probability))
	local count = counts[def.id] or 0
	assert(
		count > 0 and math.abs(count - expected) <= 5 * sigma,
		`{def.id}: saw {count}, expected {expected}`
	)
	unclaimed *= 1 - trialChance
end

local profile = Modules.ProfileSchema.new(0)
local first: typeof(Modules.Achievements.Definitions[1])?
for _, def in Modules.Achievements.Definitions do
	if def.id == "firstUltraRareTitle" then
		first = def
		break
	end
end
assert(first and Modules.Achievements.maxLevel(first) == 1)
profile.bestTitleRank = #C.Titles
profile.titles.primordial = 1
assert(B.isZero(F.achievementProgress(profile, first.id)), "Rank alone is insufficient")
profile.titles.nebula_sovereign = 1
assert(F.achievementLevel(first, F.achievementProgress(profile, first.id), 0) == 1)
profile.titles.genesis = 2
assert(F.achievementLevel(first, F.achievementProgress(profile, first.id), 1) == 1)
local before = Modules.Stats.compute(profile, 0).essenceValue
profile.achievements[first.id] = 1
local after = Modules.Stats.compute(profile, 0).essenceValue
assert(math.abs(B.toNumber(after) / B.toNumber(before) - 1.15) < 1e-12)

print(
	"Titles: catalog, exact boundary draws, seeded rates, and first ultra-rare achievement passed"
)
