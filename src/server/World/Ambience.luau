--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)

local Ambience = {}
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local RIVER_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"

type Site = {
	zone: Types.ZoneId,
	cliff: Vector3,
	motes: Vector3,
}

local SITES: { Site } = {
	{ zone = "pale_hollow", cliff = Vector3.new(-68, 7, -58), motes = Vector3.new(20, 3, -21) },
	{ zone = "rune_sanctum", cliff = Vector3.new(-48, 8, -200), motes = Vector3.new(17, 3, -179) },
	{ zone = "aura_shrine", cliff = Vector3.new(-225, 9, -32), motes = Vector3.new(-181, 7, 8) },
	{ zone = "storm_spire", cliff = Vector3.new(235, 34, 27), motes = Vector3.new(197, 29, 8) },
	{ zone = "twilight_field", cliff = Vector3.new(55, 8, 207), motes = Vector3.new(-22, 3, 207) },
	{ zone = "rift", cliff = Vector3.new(-57, 7, -382), motes = Vector3.new(-14, 4, -379) },
	{
		zone = "astral_field",
		cliff = Vector3.new(28, 167, -396),
		motes = Vector3.new(-12, 164, -376),
	},
}

local PILLAR_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.78),
	NumberSequenceKeypoint.new(0.14, 0.51),
	NumberSequenceKeypoint.new(0.51, 0.72),
	NumberSequenceKeypoint.new(0.86, 0.93),
	NumberSequenceKeypoint.new(1, 1),
})
local FALL_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.62),
	NumberSequenceKeypoint.new(0.12, 0.32),
	NumberSequenceKeypoint.new(0.56, 0.61),
	NumberSequenceKeypoint.new(1, 1),
})

local function attachment(parent: BasePart, localPosition: Vector3): Attachment
	local point = Instance.new("Attachment")
	point.Position = localPosition
	point.Parent = parent
	return point
end

local function shaft(
	parent: BasePart,
	start: Attachment,
	finish: Attachment,
	name: string,
	color: ColorSequence,
	transparency: NumberSequence,
	widthStart: number,
	widthEnd: number
): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = start
	beam.Attachment1 = finish
	beam.Color = color
	beam.Transparency = transparency
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 0.9
	beam.Segments = 16
	beam.Width0 = widthStart
	beam.Width1 = widthEnd
	beam.Parent = parent
	return beam
end

local function gatePillars(ctx: Build.Context, effects: Folder)
	for _, gate in ctx.gates:GetChildren() do
		local barrier = gate:FindFirstChild("Barrier")
		if barrier and barrier:IsA("BasePart") then
			local tint = ColorSequence.new(barrier.Color:Lerp(Build.white, 0.26), barrier.Color)
			for _, side in { -1, 1 } do
				local pose = barrier.CFrame * CFrame.new(side * barrier.Size.X * 0.48, -6.9, -2.05)
				local mount = Build.anchor(effects, "Gate Light Mount", Vector3.one, pose)
				local bottom = attachment(mount, Vector3.zero)
				local top = attachment(mount, Vector3.new(side * 1.05, 21, 0))
				shaft(mount, bottom, top, "Gate Light Pillar", tint, PILLAR_FADE, 2.5, 0.5)
			end
		end
	end
end

local function waterfall(
	parent: Instance,
	top: Vector3,
	bottom: Vector3,
	accent: Color3,
	width: number
)
	local carrier = Build.anchor(parent, "Cliff Stream Mount", Vector3.one, CFrame.new(top))
	local from = attachment(carrier, Vector3.zero)
	local to = attachment(carrier, bottom - top)
	local outward = Vector3.new(bottom.X - top.X, 0, bottom.Z - top.Z).Unit
	from.Axis = (outward - Vector3.yAxis * 0.28).Unit
	to.CFrame = CFrame.new(bottom - top) * CFrame.Angles(0, 0, -math.pi / 2)

	local colors = ColorSequence.new({
		ColorSequenceKeypoint.new(0, accent:Lerp(Build.white, 0.25)),
		ColorSequenceKeypoint.new(0.31, accent),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(87, 74, 206)),
	})
	local veil =
		shaft(carrier, from, to, "Cliff Stream Veil", colors, FALL_FADE, width, width * 0.38)
	veil.CurveSize0 = 10
	veil.CurveSize1 = 19
	veil.Brightness = 0.7

	local current = shaft(
		carrier,
		from,
		to,
		"Cliff Stream Current",
		colors,
		FALL_FADE,
		width * 0.42,
		width * 0.13
	)
	current.CurveSize0 = veil.CurveSize0
	current.CurveSize1 = veil.CurveSize1
	current.Texture = RIVER_TEXTURE
	current.TextureMode = Enum.TextureMode.Wrap
	current.TextureLength = 12
	current.TextureSpeed = 0.68
	current.ZOffset = 0.12
end

local function crystal(parent: Instance, pose: CFrame, scale: number, accent: Color3, phase: number)
	local model = Build.model(parent, "Drifting Crystal", Enum.ModelStreamingMode.Default)
	model:SetAttribute("DriftPhase", phase)
	local body = Build.wedge(
		model,
		"Suspended Facet",
		Vector3.new(0.92, 2.75, 1.24) * scale,
		pose,
		Enum.Material.Glass,
		Color3.fromRGB(148, 183, 215):Lerp(accent, 0.48)
	)
	body.Transparency = 0.17
	Build.wedge(
		model,
		"Suspended Crystal Vein",
		Vector3.new(0.18, 1.46, 0.41) * scale,
		pose * CFrame.new(0, 0.13 * scale, -0.35 * scale),
		Enum.Material.Neon,
		accent
	).Transparency =
		0.19
	model.PrimaryPart = body
end

local function moteGrove(parent: Instance, at: Vector3, accent: Color3)
	local carrier = Build.anchor(parent, "Zone Mote Grove", Vector3.new(35, 7, 29), CFrame.new(at))
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "Zone Accent Motes"
	motes.Texture = SPARKLE
	motes.Color = ColorSequence.new(accent, accent:Lerp(Build.white, 0.58))
	motes.Shape = Enum.ParticleEmitterShape.Box
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Speed = NumberRange.new(0.35, 1)
	motes.SpreadAngle = Vector2.new(25, 25)
	motes.Acceleration = Vector3.new(0.06, 0.14, 0)
	motes.Rate = 1.8
	motes.Lifetime = NumberRange.new(4.5, 7.5)
	motes.LightEmission = 0.61
	motes.LightInfluence = 0.15
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.10),
		NumberSequenceKeypoint.new(0.45, 0.24),
		NumberSequenceKeypoint.new(1, 0.075),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.24, 0.37),
		NumberSequenceKeypoint.new(0.77, 0.56),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes:SetAttribute("AmbientRadius", 100)
	motes.Enabled = false
	motes.Parent = carrier
end

local function junction(parent: Instance, at: Vector3, accent: Color3)
	local center = at + Vector3.yAxis * 0.055
	Build.ring(
		parent,
		"Junction Rune Border",
		center,
		4.65,
		12,
		0.22,
		0.073,
		Enum.Material.Neon,
		accent,
		math.pi / 12
	)
	Build.ring(
		parent,
		"Junction Rune Seal",
		center,
		2.24,
		4,
		0.19,
		0.073,
		Enum.Material.Neon,
		accent
	)
	for index = 0, 3 do
		local angle = index * math.pi / 2
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local transverse = Vector3.new(-radial.Z, 0, radial.X)
		local tip = center + radial * 4.16
		local stem = center + radial * 2.65
		Build.stroke(
			parent,
			"Junction Rune Stroke",
			stem,
			tip,
			0.22,
			0.08,
			Enum.Material.Neon,
			accent
		)
		Build.stroke(
			parent,
			"Junction Rune Spur",
			stem:Lerp(tip, 0.7),
			tip + transverse * 0.81,
			0.19,
			0.08,
			Enum.Material.Neon,
			accent
		)
	end
end

function Ambience.build(ctx: Build.Context, atmosphere: Model)
	local effects = Build.folder(atmosphere, "Cliff and Gate Ambience")
	local inlays = Build.folder(ctx.geometry, "Junction Rune Inlays")
	gatePillars(ctx, effects)

	local rng = Random.new(3716)
	for index, site in SITES do
		local accent = Build.zone(site.zone).accent
		moteGrove(effects, site.motes, accent)
		for shardIndex = 0, 2 do
			local base = site.cliff
				+ Vector3.new(
					(shardIndex - 1) * 3.7,
					rng:NextNumber(-1, 3.8),
					rng:NextNumber(-4.6, 4.6)
				)
			local pose = CFrame.new(base)
				* CFrame.Angles(
					rng:NextNumber(-0.4, 0.4),
					index + shardIndex * 1.6,
					rng:NextNumber(-0.6, 0.6)
				)
			crystal(
				effects,
				pose,
				rng:NextNumber(0.67, 1.4),
				accent,
				index * 2.3 + shardIndex * 1.8
			)
		end
	end

	local icyBlue = Color3.fromRGB(153, 219, 255)
	waterfall(effects, Vector3.new(-91, -2.9, -65), Vector3.new(-109, -66, -72), icyBlue, 7)
	waterfall(effects, Vector3.new(243, 22.7, 16), Vector3.new(260, -64, 22), icyBlue, 7)
	waterfall(
		effects,
		Vector3.new(-52, -0.7, -374),
		Vector3.new(-77, -99, -381),
		Build.zone("rift").accent,
		9
	)
	waterfall(effects, Vector3.new(35, -0.9, -411), Vector3.new(45, -87, -430), icyBlue, 6)
	waterfall(
		effects,
		Vector3.new(15, 158.6, -396),
		Vector3.new(20, 93, -424),
		Build.zone("astral_field").accent,
		8
	)

	junction(inlays, Vector3.new(0, 0.08, -63), Build.zone("rune_sanctum").accent)
	junction(inlays, Vector3.new(-67, 0.08, 0), Build.zone("aura_shrine").accent)
	junction(inlays, Vector3.new(64, 0.08, 0), Build.zone("storm_spire").accent)
	junction(inlays, Vector3.new(0, 0.08, 86), Build.zone("twilight_field").accent)
	junction(inlays, Vector3.new(0, 0.08, -229), Build.zone("rift").accent)
	junction(inlays, Vector3.new(163, 24.08, 0), Build.zone("storm_spire").accent)
	junction(inlays, Vector3.new(40, 0.08, -360), Build.zone("astral_field").accent)
end

return Ambience
