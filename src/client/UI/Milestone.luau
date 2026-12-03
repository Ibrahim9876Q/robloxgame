--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)

local Milestone = {}

local units: { [Types.UnlockKind]: string } = {
	free = "",
	lifetimeEssence = "Essence",
	ascensions = "Ascensions",
	transcendences = "Transcendences",
	galaxyLevel = "Galaxy levels",
	treeNodes = "Tree nodes",
}

function Milestone.read(
	data: Types.PlayerData,
	requirement: Types.UnlockRequirement
): (number, string)
	local current, target, met = Formulas.requirementProgress(data, requirement)
	local text = BigNum.format(math.min(current, target)) .. " / " .. BigNum.format(target)
	return if met then 1 else math.clamp(current / target, 0, 1),
		text .. " " .. units[requirement.kind]
end

return Milestone
