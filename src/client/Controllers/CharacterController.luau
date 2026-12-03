--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Effects = require(Shared.Effects)

local CharacterController = {}

function CharacterController.getRoot(character: Model?): BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Mirror the server's pad geometry for automatic requests.
function CharacterController.isStandingOnPad(root: BasePart, pad: BasePart): boolean
	local frame = pad.CFrame
	local point = frame:PointToObjectSpace(root.Position)
	local half = pad.Size * 0.5
	if pad:IsA("Part") and pad.Shape == Enum.PartType.Cylinder then
		local height = point.X * math.sign(frame.RightVector.Y) - half.X
		return height >= 0 and height <= 10 and (point.Y / half.Y) ^ 2 + (point.Z / half.Z) ^ 2 <= 1
	end
	local height = point.Y * math.sign(frame.UpVector.Y) - half.Y
	return height >= 0
		and height <= 10
		and math.abs(point.X) <= half.X
		and math.abs(point.Z) <= half.Z
end

function CharacterController.init() end

function CharacterController.start()
	local stateController = require(script.Parent.StateController)
	local player = Players.LocalPlayer
	local initial = stateController.get()
	local radius = if initial then initial.stats.collectRange else Config.BASE_COLLECT_RANGE
	local character: Model? = nil
	local pending: RBXScriptConnection? = nil
	local ring: Instance? = nil
	local setRadius: ((number) -> ())? = nil

	local function detach()
		if pending then
			pending:Disconnect()
			pending = nil
		end
		if ring then
			ring:Destroy()
			ring = nil
		elseif setRadius then
			setRadius(0)
		end
		character = nil
		setRadius = nil
	end

	local function attach(model: Model)
		detach()
		character = model
		local function apply()
			local root = model:FindFirstChild("HumanoidRootPart")
			if
				character ~= model
				or not root
				or not root:IsA("BasePart")
				or not model:FindFirstChildOfClass("Humanoid")
			then
				return
			end
			if pending then
				pending:Disconnect()
				pending = nil
			end
			setRadius = Effects.Ring.collectRange(model, radius)
			-- The effects API supplies a setter. Its character-owned pivot provides teardown.
			ring = model:FindFirstChild("EssenceCollectRange")
		end
		pending = model.ChildAdded:Connect(apply)
		apply()
	end

	local changed = stateController.changed:Connect(function(state)
		local newRadius = state.stats.collectRange
		if newRadius ~= radius then
			radius = newRadius
			if setRadius then
				setRadius(radius)
			end
		end
	end)
	local spawned = player.CharacterAdded:Connect(attach)
	local removing = player.CharacterRemoving:Connect(function(model)
		if character == model then
			detach()
		end
	end)
	if player.Character then
		attach(player.Character)
	end

	script.Destroying:Once(function()
		changed:Disconnect()
		spawned:Disconnect()
		removing:Disconnect()
		detach()
	end)
end

return CharacterController
