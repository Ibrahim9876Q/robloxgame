--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Effects = require(Shared.Effects)

local CharacterController = {}
local LIFT_SCAN_INTERVAL = 0.1
local LIFT_DURATION = 2
local LIFT_CENTER_TIME = 0.16
local LIFT_EXIT_TIME = 0.32
local LIFT_DISPLACEMENT_LIMIT = 16

type LiftRide = {
	root: BasePart,
	humanoid: Humanoid,
	start: CFrame,
	source: CFrame,
	shaftEnd: CFrame,
	destination: CFrame,
	previousPosition: Vector3,
	elapsed: number,
}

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

local function eased(from: CFrame, to: CFrame, alpha: number): CFrame
	return from:Lerp(
		to,
		TweenService:GetValue(alpha, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	)
end

local function liftPose(ride: LiftRide): CFrame
	local elapsed = ride.elapsed
	local exitStart = LIFT_DURATION - LIFT_EXIT_TIME
	if elapsed < LIFT_CENTER_TIME then
		return eased(ride.start, ride.source, elapsed / LIFT_CENTER_TIME)
	elseif elapsed < exitStart then
		return eased(
			ride.source,
			ride.shaftEnd,
			(elapsed - LIFT_CENTER_TIME) / (exitStart - LIFT_CENTER_TIME)
		)
	end
	return eased(ride.shaftEnd, ride.destination, (elapsed - exitStart) / LIFT_EXIT_TIME)
end

function CharacterController.start()
	local stateController = require(script.Parent.StateController)
	local player = Players.LocalPlayer
	local initial = stateController.get()
	local radius = if initial then initial.stats.collectRange else Config.BASE_COLLECT_RANGE
	local character: Model? = nil
	local pending: RBXScriptConnection? = nil
	local ring: Instance? = nil
	local setRadius: ((number) -> ())? = nil
	local ride: LiftRide? = nil
	local armed = true

	local function finishRide()
		local active = ride
		ride = nil
		if
			active
			and active.humanoid.Health > 0
			and active.humanoid:GetState() == Enum.HumanoidStateType.Physics
		then
			active.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end

	local function detach()
		finishRide()
		armed = true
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

	local scanElapsed = 0
	local simulation = RunService.PreSimulation:Connect(function(dt)
		local active = ride
		if active then
			local root = active.root
			if
				active.humanoid.Health <= 0
				or not root.Parent
				or (root.Position - active.previousPosition).Magnitude > LIFT_DISPLACEMENT_LIMIT
			then
				finishRide()
				return
			end
			active.elapsed = math.min(LIFT_DURATION, active.elapsed + dt)
			local pose = liftPose(active)
			root.CFrame = pose
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			active.previousPosition = pose.Position
			if active.elapsed >= LIFT_DURATION then
				finishRide()
			end
			return
		end

		scanElapsed += dt
		if scanElapsed < LIFT_SCAN_INTERVAL then
			return
		end
		scanElapsed = 0
		local root = CharacterController.getRoot(character)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local world = Workspace:FindFirstChild("World")
		local lifts = world and world:FindFirstChild("Lifts")
		if not root or not humanoid or not lifts then
			return
		end
		for _, trigger in lifts:GetChildren() do
			if not trigger:IsA("BasePart") then
				continue
			end
			local point = trigger.CFrame:PointToObjectSpace(root.Position)
			local half = trigger.Size / 2
			if
				math.abs(point.X) > half.X
				or math.abs(point.Y) > half.Y
				or math.abs(point.Z) > half.Z
			then
				continue
			end
			if not armed then
				return
			end
			local from, to = trigger:GetAttribute("From"), trigger:GetAttribute("To")
			local source, destination =
				trigger:GetAttribute("FromCFrame"), trigger:GetAttribute("ToCFrame")
			if
				typeof(from) ~= "number"
				or typeof(to) ~= "number"
				or math.abs(from - to) ~= 1
				or typeof(source) ~= "CFrame"
				or typeof(destination) ~= "CFrame"
			then
				continue
			end
			armed = false
			local shaftEnd = CFrame.new(
				source.Position.X,
				destination.Position.Y,
				source.Position.Z
			) * destination.Rotation
			ride = {
				root = root,
				humanoid = humanoid,
				start = root.CFrame,
				source = source,
				shaftEnd = shaftEnd,
				destination = destination,
				previousPosition = root.Position,
				elapsed = 0,
			}
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			return
		end
		armed = true
	end)

	script.Destroying:Once(function()
		changed:Disconnect()
		spawned:Disconnect()
		removing:Disconnect()
		simulation:Disconnect()
		detach()
	end)
end

return CharacterController
