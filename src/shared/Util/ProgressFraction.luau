--!strict
local BigNum = require(script.Parent.BigNum)
local Types = require(script.Parent.Parent.Types)

local ProgressFraction = {}
local ZERO = BigNum.zero()
local LARGE_GOAL = BigNum.new(1e6)
-- At 7,000 / 100M Essence, the Ascension display reads about 7.5%.
local ASCENSION_EXPONENT = 3.54

function ProgressFraction.read(
	current: Types.BigNum,
	goal: Types.BigNum,
	logarithmic: boolean?
): number
	if BigNum.lte(goal, ZERO) or BigNum.gte(current, goal) then
		return 1
	elseif BigNum.lte(current, ZERO) then
		return 0
	end
	if (logarithmic or BigNum.gte(goal, LARGE_GOAL)) and BigNum.log10(goal) > 0 then
		-- One unit is the origin of the logarithmic display scale.
		return math.clamp(BigNum.log10(current) / BigNum.log10(goal), 0, 1)
	end
	return math.clamp(BigNum.toNumber(BigNum.div(current, goal)), 0, 1)
end

function ProgressFraction.ascension(current: Types.BigNum, goal: Types.BigNum): number
	return ProgressFraction.read(current, goal, true) ^ ASCENSION_EXPONENT
end

return ProgressFraction
