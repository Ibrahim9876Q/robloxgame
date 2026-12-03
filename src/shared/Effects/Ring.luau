--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local Ring = {}

function Ring.collectRange(character: Model, radius: number): (number) -> ()
	local wanted = radius
	local function setRadius(value: number)
		if value >= 0 and value < math.huge then
			wanted = value
		end
	end
	if not RunService:IsClient() then
		return setRadius
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return setRadius
	end
	local player = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local old = character:FindFirstChild("EssenceCollectRange")
	if old then
		old:Destroy()
	end
	local pivot = Fx.pivot("EssenceCollectRange", root.CFrame, character)
	local outer = Geometry.circle(pivot, ColorSequence.new(Fx.white), 12, 0.59, 0.085, 0.78)
	local inner = Geometry.circle(pivot, ColorSequence.new(Fx.white), 4, 0.89, 0.038, 0.36)
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character }
	ray.RespectCanCollide = true
	local current = if radius >= 0 and radius < math.huge then radius else 0
	wanted = current
	local last = os.clock()
	local nextGround = 0
	local groundDelta = 3
	local tier = 0
	local currentColor: ColorSequence?
	local lastDrawn = -1
	local lastReduced: boolean?

	Motion.watch(pivot, 40, function(now)
		local dt = now - last
		last = now
		local reduced = Motion.isReduced()
		if now >= nextGround then
			nextGround = now + 0.1
			local floor = Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), ray)
			local foot = root.Size.Y * 0.5
				+ (
					if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
						then humanoid.HipHeight
						else 2
				)
			groundDelta = if floor and floor.Distance <= foot + 0.9 then floor.Distance else foot
		end
		local attribute = if player then player:GetAttribute("EssenceTier") else nil
		local nextTier = if typeof(attribute) == "number" then attribute else 1
		if nextTier ~= tier or not currentColor then
			tier = nextTier
			local def = Config.EssenceTiers[tier] or Config.EssenceTiers[1]
			local palette = if def.index == 9
				then Fx.rainbow
				else ColorSequence.new(def.color, def.accent)
			currentColor = palette
			for _, beam in outer.beams do
				beam.Color = palette
			end
			for _, beam in inner.beams do
				beam.Color = palette
			end
		end

		current += (wanted - current) * (1 - math.exp(-dt * 15))
		pivot.CFrame = CFrame.new(root.Position - Vector3.new(0, groundDelta - 0.09, 0))
			* CFrame.Angles(0, if reduced then 0 else now * 0.29, 0)
		if math.abs(current - lastDrawn) > 0.008 or lastReduced ~= reduced then
			lastDrawn = current
			lastReduced = reduced
			Geometry.resize(outer, current, 0, CFrame.identity)
			Geometry.resize(inner, math.max(current - 0.23, 0), 0.13, CFrame.identity)
			for _, beam in outer.beams do
				beam.Enabled = current > 0.12
			end
			for _, beam in inner.beams do
				beam.Enabled = current > 0.3 and not reduced
			end
		end
	end)
	return setRadius
end

return Ring
