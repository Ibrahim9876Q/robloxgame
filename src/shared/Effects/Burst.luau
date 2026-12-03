--!strict
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local Burst = {}

local rng = Random.new()
local fade: { NumberSequence } = table.create(16)
for i = 1, 16 do
	fade[i] = NumberSequence.new(0.09 + 0.91 * (i - 1) / 15)
end

local live: { BasePart } = {}
local shakeName = "EssenceBurstShake"

local function holder(name: string, position: Vector3, parent: Instance, lifetime: number): Part
	if #live >= 8 then
		local oldest = table.remove(live, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	local part = Fx.pivot(name, CFrame.new(position), parent)
	table.insert(live, part)
	part.Destroying:Once(function()
		local i = table.find(live, part)
		if i then
			table.remove(live, i)
		end
	end)
	Debris:AddItem(part, lifetime)
	return part
end

local function shockwave(
	pivot: BasePart,
	palette: ColorSequence,
	finalRadius: number,
	delayTime: number,
	lifetime: number,
	floorHeight: number,
	width: number
)
	local waveAnchor = Fx.pivot("Shockwave", pivot.CFrame, pivot)
	local ring = Geometry.circle(waveAnchor, palette, 4, 1, width, 0.9)
	local plane = CFrame.new(0, floorHeight, 0)
	local start = os.clock() + delayTime
	local texture: ImageLabel?
	if not Motion.isReduced() then
		local canvas =
			Sigil.canvas(waveAnchor, 2.45 * finalRadius, CFrame.new(0, floorHeight + 0.04, 0))
		texture = Sigil.image(canvas, "shockwave", palette.Keypoints[1].Value, 0.08, 1, 1)
	end
	Motion.watch(waveAnchor, 50, function(now)
		local progress = math.clamp((now - start) / lifetime, 0, 1)
		if progress == 1 then
			waveAnchor:Destroy()
			return
		end
		local active = now >= start
		local radius = 1.1 + finalRadius * (1 - (1 - progress) ^ 2)
		if texture then
			local scale = radius / finalRadius
			texture.Size = UDim2.fromScale(scale, scale)
			texture.ImageTransparency = if active then 0.19 + 0.81 * progress else 1
		end
		ring.width = width * (1 - 0.76 * progress)
		Geometry.resize(ring, radius, 0, plane)
		local alpha = fade[math.floor(progress * 15) + 1]
		for _, beam in ring.beams do
			beam.Enabled = active
			beam.Transparency = alpha
		end
	end)
end

local function shake(character: Model, strength: number)
	local player = Players.LocalPlayer
	if not player or player.Character ~= character or Motion.isReduced() then
		return
	end
	local start = os.clock()
	local duration = 0.32
	RunService:UnbindFromRenderStep(shakeName)
	RunService:BindToRenderStep(shakeName, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - start
		if t >= duration or player.Character ~= character then
			RunService:UnbindFromRenderStep(shakeName)
			return
		end
		local camera = Workspace.CurrentCamera
		if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
			local decay = (1 - t / duration) ^ 2 * strength
			camera.CFrame *= CFrame.new(
				math.sin(t * 83) * decay,
				math.sin(t * 113) * decay * 0.66,
				0
			)
		end
	end)
end

local function particles(
	pivot: BasePart,
	palette: ColorSequence,
	strength: number,
	reduced: boolean
)
	local scatter = Fx.particles(
		pivot,
		Fx.spark,
		palette,
		0,
		NumberRange.new(0.38, 0.92),
		NumberRange.new(11 * strength, 26 * strength),
		NumberSequence.new(0.68 * strength, 0.04)
	)
	scatter.SpreadAngle = Vector2.new(165, 165)
	scatter.Acceleration = Vector3.new(0, -19, 0)
	scatter.Drag = 4
	Textures.bind(scatter, "star")
	scatter:Emit(if reduced then 16 else math.floor(49 * strength))
	if not reduced then
		local haze = Fx.particles(
			pivot,
			Fx.soft,
			palette,
			0,
			NumberRange.new(0.27, 0.62),
			NumberRange.new(6, 16),
			NumberSequence.new(2.5 * strength, 4.1 * strength)
		)
		haze.SpreadAngle = Vector2.new(55, 55)
		Textures.bind(haze, "glow")
		haze.Transparency = NumberSequence.new(0.66, 1)
		haze:Emit(math.floor(12 * strength))
	end
end

local function column(pivot: BasePart, palette: ColorSequence, strength: number)
	local base = Fx.attach(pivot, Vector3.new(0, -2, 0))
	local sky = Fx.attach(pivot, Vector3.new(0, 18 * strength, 0))
	for i = 1, 3 do
		local width = i * strength * 1.13
		local beam = Fx.beam(
			base,
			sky,
			if i == 1 then ColorSequence.new(Fx.white) else palette,
			width,
			width * 0.32
		)
		beam.Transparency = NumberSequence.new(0.12 + i * 0.16, 1)
		Textures.bind(beam, "ray")
		beam.TextureSpeed = 0
		Fx.tween(
			beam,
			TweenInfo.new(0.65 + i * 0.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{
				Width0 = 0,
				Width1 = 0,
			}
		)
	end
end

local function ascensionCrown(pivot: BasePart, floor: number, palette: ColorSequence)
	local charge = Fx.pivot("AscensionCrown", pivot.CFrame, pivot)
	local floorFrame = CFrame.new(0, floor + 0.15, 0)
	local circle = Geometry.circle(charge, palette, 10, 0.34, 0.19, 0.86)
	local bases: { Attachment } = table.create(7)
	local tips: { Attachment } = table.create(7)
	local rays: { Beam } = table.create(7)
	for i = 1, 7 do
		local bottom = Fx.attach(charge, Vector3.zero)
		local top = Fx.attach(charge, Vector3.zero)
		local ray = Fx.beam(bottom, top, palette, 2.1, 0.06)
		Textures.bind(ray, "ray")
		ray.TextureSpeed = 0
		ray.CurveSize0 = 1.85
		ray.CurveSize1 = -3.4
		ray.Transparency = NumberSequence.new(0.24, 1)
		bases[i] = bottom
		tips[i] = top
		rays[i] = ray
	end
	local started = os.clock()
	Motion.watch(charge, 48, function(now)
		local progress = math.clamp((now - started) / 0.95, 0, 1)
		if progress >= 1 then
			charge:Destroy()
			return
		end
		local expansion = 1 - (1 - progress) ^ 3
		local radius = 1.8 + 8.3 * expansion
		local rotation = progress * 1.9
		local height = 4 + 18 * expansion
		Geometry.resize(circle, radius, rotation, floorFrame)
		local alpha = fade[math.floor(progress * 15) + 1]
		for _, edge in circle.beams do
			edge.Transparency = alpha
		end
		for i, bottom in bases do
			local angle = i * math.pi * 2 / 7 + rotation
			local lean = angle + 0.9
			bottom.CFrame = CFrame.fromMatrix(
				Vector3.new(math.cos(angle) * radius, floor, math.sin(angle) * radius),
				Vector3.new(-math.sin(angle), 0, math.cos(angle)),
				Vector3.yAxis
			)
			tips[i].CFrame = CFrame.fromMatrix(
				Vector3.new(math.cos(lean) * radius * 1.3, height, math.sin(lean) * radius * 1.3),
				Vector3.new(math.sin(lean), 0, -math.cos(lean)),
				Vector3.yAxis
			)
			rays[i].Width0 = 2.1 * (1 - progress)
		end
	end)
end

local function cinematic(
	character: Model,
	primary: Color3,
	accent: Color3,
	strength: number,
	isVoid: boolean
)
	if not RunService:IsClient() then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local floor = -(
			root.Size.Y * 0.5
			+ (
				if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
					then humanoid.HipHeight
					else 2
			)
		) + 0.13
	local reduced = Motion.isReduced()
	local palette = ColorSequence.new(primary, accent)
	local pivot =
		holder(if isVoid then "TranscendVFX" else "AscendVFX", root.Position, character, 1.45)
	shockwave(
		pivot,
		palette,
		(if reduced then 8 elseif isVoid then 18 else 25) * strength,
		0,
		0.78,
		floor,
		0.23 * strength
	)
	particles(pivot, palette, strength, reduced)

	if not reduced then
		shockwave(
			pivot,
			palette,
			(if isVoid then 9 else 16) * strength,
			0.14,
			0.74,
			floor + 0.18,
			0.15 * strength
		)
		column(pivot, palette, strength * 1.3)
		local light = Fx.light(pivot, primary, 25 * strength, 4 * strength)
		Fx.tween(light, TweenInfo.new(0.72), { Brightness = 0 })

		if not isVoid then
			ascensionCrown(pivot, floor, palette)
		else
			local dark = Fx.part(
				"Aether Core",
				Vector3.one * 2.4,
				pivot.CFrame,
				Color3.fromRGB(22, 4, 39),
				0.13
			)
			dark.Material = Enum.Material.SmoothPlastic
			dark.Shape = Enum.PartType.Ball
			dark.Parent = pivot
			Fx.tween(dark, TweenInfo.new(0.43, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = Vector3.one * 8.7,
				Transparency = 1,
			})
			shockwave(
				pivot,
				ColorSequence.new(Color3.fromRGB(181, 87, 255), Fx.white),
				16 * strength,
				0.23,
				0.79,
				floor + 0.36,
				0.12
			)
		end
	end
	shake(character, (if isVoid then 0.14 else 0.2) * strength)
end

function Burst.ascend(character: Model, tier: number)
	local def = Config.EssenceTiers[tier] or Config.EssenceTiers[1]
	cinematic(character, def.color, def.accent, 1, false)
end

function Burst.transcend(character: Model)
	cinematic(character, Color3.fromRGB(255, 47, 211), Color3.fromRGB(109, 55, 234), 1.55, true)
end

local function gateBounds(position: Vector3): (CFrame, Vector3)
	local world = Workspace:FindFirstChild("World")
	local gates = world and world:FindFirstChild("Gates")
	if gates then
		for _, gate in gates:GetChildren() do
			local barrier = gate:FindFirstChild("Barrier")
			if
				barrier
				and barrier:IsA("BasePart")
				and (barrier.Position - position).Magnitude < 0.5
			then
				return barrier.CFrame, barrier.Size * 0.5
			end
		end
	end
	return CFrame.new(position), Vector3.new(2.7, 2.5, 0.32)
end

function Burst.unlock(position: Vector3, color: Color3)
	if not RunService:IsClient() then
		return
	end
	local pivot = holder("GateShatter", position, Workspace, 1.35)
	local palette = ColorSequence.new(color:Lerp(Fx.white, 0.6), color)
	local reduced = Motion.isReduced()
	local gate, half = gateBounds(position)
	particles(pivot, palette, 0.85, reduced)
	shockwave(pivot, palette, math.clamp(half.X + 2, 8.2, 15), 0, 0.65, -half.Y + 0.18, 0.13)
	for i = 1, if reduced then 7 else 25 do
		local yaw = i * 2.39996
		local size = rng:NextNumber(0.22, 0.68)
		local x = rng:NextNumber(-0.93, 0.93)
		local y = rng:NextNumber(-0.87, 0.87)
		local direction =
			gate:VectorToWorldSpace(Vector3.new(x, rng:NextNumber(0.08, 0.65), math.sin(yaw)))
		local frame = gate
			* CFrame.new(x * half.X, y * half.Y, rng:NextNumber(-half.Z, half.Z))
			* CFrame.Angles(yaw, i, yaw * 0.7)
		local shard = Fx.part(
			"Barrier Shard",
			Vector3.new(size * 0.54, size * 2.65, size * 0.36),
			frame,
			color:Lerp(Fx.white, rng:NextNumber(0.16, 0.63)),
			0.07
		)
		shard.Parent = pivot
		Fx.tween(
			shard,
			TweenInfo.new(
				rng:NextNumber(0.38, 0.73),
				Enum.EasingStyle.Quart,
				Enum.EasingDirection.Out
			),
			{
				CFrame = (frame + direction * rng:NextNumber(3.5, 9) - Vector3.new(0, 1.5, 0))
					* CFrame.Angles(i, yaw * 1.6, yaw),
				Size = shard.Size * 0.17,
				Transparency = 1,
			}
		)
	end
end

return Burst
