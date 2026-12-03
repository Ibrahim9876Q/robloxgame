--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Workspace = game:GetService("Workspace")

local Config = require(Shared.Config)
local Effects = require(Shared.Effects)
local Formulas = require(Shared.Formulas)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)

export type Status = {
	unlocked: boolean,
	current: number,
	target: number,
	label: string,
}

local BURST_RANGE = 120
local statuses: { [string]: Status } = {}
local RequirementController = {
	changed = Signal.new() :: Signal.Signal<string, Status>,
}

-- Activity panels use their owning zone's ID. Altar panels use their altar ID.
function RequirementController.get(id: string): Status?
	return statuses[id]
end

local function update(
	id: string,
	requirement: Types.UnlockRequirement,
	current: number,
	target: number,
	unlocked: boolean
): boolean
	current = if unlocked then target else math.min(current, target)
	local previous = statuses[id]
	if previous and previous.unlocked == unlocked and previous.current == current then
		return false
	end
	local value = table.freeze({
		unlocked = unlocked,
		current = current,
		target = target,
		label = requirement.label,
	})
	statuses[id] = value
	RequirementController.changed:Fire(id, value)
	return previous ~= nil and not previous.unlocked and unlocked
end

function RequirementController.init()
	local stateController = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)

	local function burst(anchor: Instance?, color: Color3)
		local root = character.getRoot(Players.LocalPlayer.Character)
		if
			anchor
			and anchor:IsA("BasePart")
			and root
			and (root.Position - anchor.Position).Magnitude <= BURST_RANGE
		then
			Effects.Burst.unlock(anchor.Position, color)
		end
	end

	local function apply(state: Types.ClientState)
		local data = state.data
		local world = Workspace:FindFirstChild("World")
		local gates = world and world:FindFirstChild("Gates")
		local altars = world and world:FindFirstChild("RuneAltars")
		for _, zone in Config.Zones do
			local current, target = Formulas.requirementProgress(data, zone.requirement)
			local unlocked = zone.requirement.kind == "free" or data.zones[zone.id] == true
			if update(zone.id, zone.requirement, current, target, unlocked) then
				local entry = gates and gates:FindFirstChild(zone.id)
				burst(entry and entry:FindFirstChild("Sign"), zone.accent)
			end
		end
		for _, altar in Config.RuneAltars do
			local current, target, met = Formulas.requirementProgress(data, altar.requirement)
			if update(altar.id, altar.requirement, current, target, met) then
				burst(altars and altars:FindFirstChild(altar.id), altar.color)
			end
		end
	end
	local changed = stateController.changed:Connect(apply)
	local initial = stateController.get()
	if initial then
		apply(initial)
	end
	script.Destroying:Once(function()
		changed:Disconnect()
		RequirementController.changed:DisconnectAll()
		table.clear(statuses)
	end)
end

function RequirementController.start() end

return RequirementController
