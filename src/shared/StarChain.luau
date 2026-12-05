--!strict
local Space = require(script.Parent.Config.Space)

local StarChain = {}

-- A collection batch counts as one step only after traversing the field.
function StarChain.advance(step: number, age: number, distance: number): (number, boolean, number)
	if age > Space.STAR_CHAIN_WINDOW or step == 0 then
		return 1, true, 1
	end
	if distance < Space.STAR_CHAIN_STEP_DISTANCE then
		return step, false, 1
	end
	local nextStep = math.min(step + 1, Space.STAR_CHAIN_MAX)
	local bonusSteps = math.max(0, nextStep - Space.STAR_CHAIN_BONUS_AT + 1)
	return nextStep, true, 1 + bonusSteps * Space.STAR_CHAIN_STEP_BONUS
end

return StarChain
