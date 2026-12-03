--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local Ring = {}
local directions = { Vector3.zero, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
local outerFade: { NumberSequence } = {}
local innerFade: { NumberSequence } = {}
for i = 0, 20 do
	outerFade[i] = NumberSequence.new(1 - i / 20 * 0.85)
	innerFade[i] = NumberSequence.new(1 - i / 20 * 0.53)
end

local function spring(
	value: Vector3,
	velocity: Vector3,
	goal: Vector3,
	omega: number,
	dt: number
): (Vector3, Vector3)
	local displacement = value - goal
	local impulse = velocity + displacement * omega
	local decay = math.exp(-omega * dt)
	return goal + (displacement + impulse * dt) * decay, (velocity - impulse * omega * dt) * decay
end

function Ring.collectRange(character: Model, radius: number): (number) -> ()
	local wanted = if radius >= 0 and radius < math.huge then radius else 0
	local function setRadius(value: number)
		if value >= 0 and value < math.huge then
			wanted = value
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not RunService:IsClient() or not root or not root:IsA("BasePart") then
		return setRadius
	end
	local player = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local old = character:FindFirstChild("EssenceCollectRange")
	if old then
		old:Destroy()
	end
	local pivot = Fx.pivot("EssenceCollectRange", root.CFrame, character)
	local outer = Geometry.circle(pivot, ColorSequence.new(Fx.white), 4, 1, 0.12, 0.85)
	local inner = Geometry.circle(pivot, ColorSequence.new(Fx.white), 8, 0.62, 0.055, 0.53)
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character }
	ray.RespectCanCollide = true
	ray.IgnoreWater = true
	local samples: { [number]: Vector3? } = table.create(5)
	local position, linearVelocity = root.Position, Vector3.zero
	local slope, tiltVelocity = Vector3.zero, Vector3.zero
	local current, lastDrawn, tier = wanted, -1, 0
	local alpha, lastFade = 0, -1
	local lastReduced: boolean?

	local render = RunService.PreRender:Connect(function(dt)
		local center = root.Position
		local foot = root.Size.Y * 0.5
			+ (
				if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
					then humanoid.HipHeight
					else 2
			)
		local origin = center + Vector3.yAxis * 3
		local depth = Vector3.yAxis * -(foot + 10)
		local sampleRadius = math.max(current, 0.8)
		local count, sum = 0, Vector3.zero
		for i, direction in directions do
			local hit = Workspace:Raycast(origin + direction * sampleRadius, depth, ray)
			local point = if hit and hit.Normal.Y > 0.32 then hit.Position - center else nil
			if point then
				samples[i] = point
				count += 1
				sum += point
			else
				samples[i] = nil
			end
		end
		local floorHit = samples[1]
		local state = if humanoid then humanoid:GetState() else Enum.HumanoidStateType.Running
		local grounded = floorHit
			and -floorHit.Y <= foot + 0.6
			and state ~= Enum.HumanoidStateType.Jumping
			and state ~= Enum.HumanoidStateType.Freefall
			and state ~= Enum.HumanoidStateType.Dead
		local goal = center - Vector3.yAxis * foot
		local targetSlope = slope
		if floorHit and count > 0 then
			local mean = sum / count
			local xx, zz, xz, xy, zy = 0, 0, 0, 0, 0
			for _, point in samples do
				if not point then
					continue
				end
				local p = point - mean
				xx += p.X * p.X
				zz += p.Z * p.Z
				xz += p.X * p.Z
				xy += p.X * p.Y
				zy += p.Z * p.Y
			end
			local det = xx * zz - xz * xz
			local x = if det > 1e-4
				then (xy * zz - zy * xz) / det
				else if xx > 0 then xy / xx else 0
			local z = if det > 1e-4
				then (zy * xx - xy * xz) / det
				else if zz > 0 then zy / zz else 0
			targetSlope = Vector3.new(x, 0, z)
			if targetSlope.Magnitude > 1.15 then
				targetSlope = targetSlope.Unit * 1.15
			end
			goal = center + Vector3.yAxis * (mean.Y - mean:Dot(targetSlope))
		end

		if (position - goal).Magnitude > 14 then
			position, linearVelocity = goal, Vector3.zero
			slope, tiltVelocity = targetSlope, Vector3.zero
			alpha = 0
		else
			local velocity = root.AssemblyLinearVelocity
			-- A small horizontal lead cancels most of the spring's walking lag.
			goal += Vector3.new(velocity.X, 0, velocity.Z) * 0.045
			position, linearVelocity = spring(position, linearVelocity, goal, 35, dt)
			slope, tiltVelocity = spring(slope, tiltVelocity, targetSlope, 22, dt)
		end
		local displayY = position.Y
		if grounded then
			-- Lift the drawn plane enough to clear the highest sampled tread even while tilt settles.
			for _, point in samples do
				if point then
					local worldPoint = center + point
					displayY = math.max(displayY, worldPoint.Y - (worldPoint - position):Dot(slope))
				end
			end
		end
		local normal = Vector3.new(-slope.X, 1, -slope.Z).Unit
		local right = Vector3.new(1, slope.X, 0).Unit
		local reduced = Motion.isReduced()
		pivot.CFrame = CFrame.fromMatrix(
			Vector3.new(position.X, displayY + 0.11, position.Z),
			right,
			normal
		) * CFrame.Angles(0, if reduced then 0 else os.clock() * 0.67, 0)

		local attribute = if player then player:GetAttribute("EssenceTier") else nil
		local nextTier = if typeof(attribute) == "number" then attribute else 1
		if nextTier ~= tier then
			tier = nextTier
			local def = Config.EssenceTiers[tier] or Config.EssenceTiers[1]
			local palette = if def.index == 9
				then Fx.rainbow
				else ColorSequence.new(def.color, def.accent)
			for _, beam in outer.beams do
				beam.Color = palette
			end
			for _, beam in inner.beams do
				beam.Color = palette
			end
		end
		current += (wanted - current) * (1 - math.exp(-dt * 15))
		if math.abs(current - lastDrawn) > 0.008 then
			lastDrawn = current
			Geometry.resize(outer, current, 0, CFrame.identity)
			Geometry.resize(inner, math.max(current - 0.23, 0), 0.13, CFrame.identity)
		end
		alpha += ((if grounded and current > 0.12 then 1 else 0) - alpha) * (1 - math.exp(
			-dt * (if grounded then 17 else 22)
		))
		local fade = math.clamp(math.round(alpha * 20), 0, 20)
		if fade ~= lastFade or reduced ~= lastReduced then
			lastFade, lastReduced = fade, reduced
			for _, beam in outer.beams do
				beam.Enabled = fade > 0
				beam.Transparency = outerFade[fade]
			end
			for _, beam in inner.beams do
				beam.Enabled = fade > 0 and not reduced
				beam.Transparency = innerFade[fade]
			end
		end
	end)
	pivot.Destroying:Once(function()
		render:Disconnect()
	end)
	return setRadius
end

return Ring
