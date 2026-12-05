--!strict

local RuneSampling = {}
local SMALL_MEAN = 24
local TAIL_LIMIT = 128

type RuneOdds = { id: string, probability: number }

-- Use the discrete law at the extremes and a normal approximation in the
-- dense middle. The work is bounded even for billions of trials.
function RuneSampling.binomial(
	trials: number,
	probability: number,
	randomUnit: () -> number
): number
	if trials == 0 or probability <= 0 then
		return 0
	elseif probability >= 1 then
		return trials
	end

	local complement = probability > 0.5
	local p = if complement then 1 - probability else probability
	local q = 1 - p
	local mean = trials * p
	local count: number
	if mean <= SMALL_MEAN then
		-- log(1 - p), corrected when rounding 1 - p loses precision.
		local logQ = if q == 1 then -p else math.log(q) * (p / (1 - q))
		local mass = math.exp(trials * logQ)
		local sample = randomUnit()
		count = 0
		while sample > mass and count < math.min(trials, TAIL_LIMIT) do
			sample -= mass
			count += 1
			mass *= ((trials - count + 1) * p) / (count * q)
		end
	else
		local normal = math.sqrt(-2 * math.log(1 - randomUnit()))
			* math.cos(2 * math.pi * randomUnit())
		count = math.clamp(math.round(mean + math.sqrt(mean * q) * normal), 0, trials)
	end
	return if complement then trials - count else count
end

function RuneSampling.rollCounts(
	odds: { RuneOdds },
	counts: { [string]: number },
	trials: number,
	randomUnit: () -> number
)
	local remaining = trials
	local remainingProbability = 1
	for index, outcome in odds do
		-- The shared odds are unconditional. Each binomial sees only unassigned rolls.
		local amount = if index == #odds
			then remaining
			else RuneSampling.binomial(
				remaining,
				outcome.probability / remainingProbability,
				randomUnit
			)
		if amount > 0 then
			counts[outcome.id] = (counts[outcome.id] or 0) + amount
			remaining -= amount
			if remaining == 0 then
				break
			end
		end
		remainingProbability -= outcome.probability
	end
end

return RuneSampling
