--!strict
local BigNum = require(script.Parent.BigNum)
local Types = require(script.Parent.Parent.Types)

local ProgressFraction = {}
local ZERO = BigNum.zero()
local LARGE_GOAL = BigNum.new(1e6)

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

return ProgressFraction
