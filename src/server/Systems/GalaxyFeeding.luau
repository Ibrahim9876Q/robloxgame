--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)

local GalaxyFeeding = {}

local function feedXp(galaxy: Types.GalaxyState, xp: Types.BigNum)
	local maxLevel = Config.Space.GALAXY_STAGES[galaxy.stage].maxLevel
	local remaining = BigNum.add(galaxy.xp, xp)
	while galaxy.level < maxLevel do
		local cost = Formulas.galaxyLevelXp(galaxy.stage, galaxy.level)
		if BigNum.lt(remaining, cost) then
			galaxy.xp = remaining
			return
		end
		remaining = BigNum.sub(remaining, cost)
		galaxy.level += 1
	end
	galaxy.xp = BigNum.zero()
end

function GalaxyFeeding.feed(
	galaxy: Types.GalaxyState,
	balance: Types.BigNum,
	multiplier: number
): Types.BigNum
	local maxLevel = Config.Space.GALAXY_STAGES[galaxy.stage].maxLevel
	local needed = BigNum.zero()
	for level = galaxy.level, maxLevel - 1 do
		needed = BigNum.add(needed, Formulas.galaxyLevelXp(galaxy.stage, level))
	end
	needed = BigNum.max(BigNum.sub(needed, galaxy.xp), BigNum.zero())
	-- ceil(x) = -floor(-x), keeping the spend in BigNum throughout.
	local cost = BigNum.neg(BigNum.floor(BigNum.neg(BigNum.divNum(needed, multiplier))))
	if BigNum.gte(balance, cost) then
		galaxy.level = maxLevel
		galaxy.xp = BigNum.zero()
		return cost
	end
	feedXp(galaxy, BigNum.mulNum(balance, multiplier))
	return balance
end

return GalaxyFeeding
