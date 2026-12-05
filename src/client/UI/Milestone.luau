--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local ProgressFraction = require(Shared.Util.ProgressFraction)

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
): (number, string, boolean)
	local current, target, met = Formulas.requirementProgress(data, requirement)
	if requirement.kind == "free" then
		return 1, "Open", true
	end
	local text = BigNum.format(math.min(current, target)) .. " / " .. BigNum.format(target)
	return if met then 1 else ProgressFraction.read(BigNum.new(current), BigNum.new(target)),
		text .. " " .. units[requirement.kind],
		met
end

function Milestone.label(requirement: Types.UnlockRequirement): string
	local kind = requirement.kind
	if kind == "free" then
		return "Open"
	end
	if kind == "galaxyLevel" then
		return "Requires Galaxy Level " .. BigNum.format(requirement.amount)
	end
	local unit = units[requirement.kind]
	if requirement.amount == 1 and kind ~= "lifetimeEssence" then
		unit = unit:sub(1, -2)
	end
	return "Requires " .. BigNum.format(requirement.amount) .. " " .. unit
end

return Milestone
