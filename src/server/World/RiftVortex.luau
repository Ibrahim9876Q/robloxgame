--!strict

local Build = require(script.Parent.Build)
local Effects = require(script.Parent.EndgameEffects)

local RiftVortex = {}
local CENTER = Vector3.new(0, 27, -399)
local FRAME = CFrame.lookAt(CENTER, CENTER + Vector3.zAxis)
local VIOLET = Color3.fromRGB(148, 66, 255)
local MAGENTA = Color3.fromRGB(246, 82, 237)
local HOT = Color3.fromRGB(255, 170, 250)
local UMBRA = Color3.fromRGB(12, 6, 23)
local ARC_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.46),
	NumberSequenceKeypoint.new(0.47, 0.22),
	NumberSequenceKeypoint.new(1, 0.44),
})

local function onRing(frame: CFrame, angle: number, radius: number): Vector3
	return frame:PointToWorldSpace(
		Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0)
	)
end

local function ring(
	parent: Instance,
	frame: CFrame,
	radius: number,
	width: number,
	count: number,
	tint: Color3,
	gaps: boolean
)
	for index = 0, count - 1 do
		if not gaps or index % 3 == 0 then
			local start = (index + (if gaps then 0.12 else 0)) * 2 * math.pi / count
			local finish = (index + (if gaps then 0.83 else 1)) * 2 * math.pi / count
			local segment = Build.stroke(
				parent,
				"Vortex Halo",
				onRing(frame, start, radius),
				onRing(frame, finish, radius),
				width,
				width * 0.7,
				Enum.Material.Neon,
				tint
			)
			segment.Transparency = if gaps then 0.22 else 0.11
		end
	end
end

local function disk(
	parent: Instance,
	name: string,
	frame: CFrame,
	radius: number,
	depth: number,
	tint: Color3
): Part
	local core = Build.part(
		parent,
		name,
		Vector3.new(depth, radius * 2, radius * 2),
		frame * CFrame.Angles(0, math.pi / 2, 0),
		Enum.Material.SmoothPlastic,
		tint
	)
	core.Shape = Enum.PartType.Cylinder
	return core
end

local function spiral(parent: Instance, frame: CFrame, phase: number, speed: number, tint: Color3)
	local arm = Build.model(parent, "Rotating Vortex Arm", Enum.ModelStreamingMode.Default)
	arm:SetAttribute("DriftPhase", phase)
	arm:SetAttribute("DriftSpin", speed)
	arm:SetAttribute("DriftAxis", Vector3.zAxis)
	arm:SetAttribute("DriftBob", 0)
	arm:SetAttribute("DriftRadius", 180)
	local carrier = Build.anchor(arm, "Vortex Pivot", Vector3.one, frame)
	arm.PrimaryPart = carrier

	local stepCount = 18
	local previous: Attachment? = nil
	local previousWidth = 0.38
	local gradient = ColorSequence.new(tint, tint:Lerp(HOT, 0.35))
	for index = 0, stepCount do
		local t = index / stepCount
		local angle = phase + t * 5.4
		local radius = 3.25 + t * 19.4
		local radial = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local tangent = (radial * 19.4 + Vector3.new(-radial.Y, radial.X, 0) * radius * 5.4).Unit
		local up = Vector3.new(-tangent.Y, tangent.X, 0)
		local point = Effects.point(carrier, CFrame.fromMatrix(radial * radius, tangent, up))
		local width = 0.42 + math.sin(t * math.pi) * 2.42 + t * 0.32
		if previous then
			local beam = Effects.beam(
				carrier,
				"Vortex Current",
				previous,
				point,
				gradient,
				previousWidth,
				width,
				ARC_FADE
			)
			local handle = (point.Position - previous.Position).Magnitude * 0.37
			beam.CurveSize0 = handle
			beam.CurveSize1 = handle
			beam.Segments = 5
		end
		previous = point
		previousWidth = width
	end
end

local function tether(parent: Instance, from: Vector3, to: Vector3, tint: Color3)
	local mount = Build.anchor(parent, "Vortex Tether Mount", Vector3.one, CFrame.new(from))
	local delta = to - from
	local first = Effects.point(mount, CFrame.new())
	local finish = Effects.point(mount, CFrame.new(delta))
	local fade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.83),
		NumberSequenceKeypoint.new(0.4, 0.52),
		NumberSequenceKeypoint.new(1, 0.9),
	})
	local beam = Effects.beam(
		mount,
		"Vortex Tether",
		first,
		finish,
		ColorSequence.new(tint, VIOLET),
		1.48,
		0.2,
		fade
	)
	beam.CurveSize0 = if delta.X > 0 then 10 else -10
	beam.CurveSize1 = if delta.X > 0 then 7 else -7
end

function RiftVortex.build(geometry: Instance, atmosphere: Model, accent: Color3)
	local portal = Build.model(geometry, "Transcendence Vortex", Enum.ModelStreamingMode.Atomic)
	disk(portal, "Vortex Umbra", FRAME * CFrame.new(0, 0, 0.7), 21.5, 0.68, UMBRA)
	disk(
		portal,
		"Vortex Dark Core",
		FRAME * CFrame.new(0, 0, -0.09),
		5.15,
		0.77,
		Color3.fromRGB(6, 3, 13)
	)

	ring(portal, FRAME * CFrame.Angles(0.13, 0.04, 0), 25.22, 0.82, 44, accent, false)
	ring(
		portal,
		FRAME * CFrame.new(0, 0, -0.48) * CFrame.Angles(-0.17, 0.14, 0),
		23.22,
		0.36,
		40,
		VIOLET,
		false
	)
	ring(portal, FRAME * CFrame.new(0, 0, -0.65), 27.1, 0.7, 36, HOT, true)
	ring(portal, FRAME * CFrame.new(0, 0, -0.68), 5.5, 0.31, 20, MAGENTA, false)
	for _, side in { -1, 1 } do
		local mount = Build.anchor(
			portal,
			"Vortex Rim Light",
			Vector3.one,
			FRAME * CFrame.new(side * 21.5, -9, -3.5)
		)
		Build.pointLight(mount, accent, 25, 1.65)
	end

	local active = Build.folder(atmosphere, "Rift Vortex Effects")
	spiral(active, FRAME * CFrame.new(0, 0, -1.25), 0, 0.24, MAGENTA)
	spiral(active, FRAME * CFrame.new(0, 0, -1.82), math.pi, 0.24, VIOLET)
	spiral(
		active,
		FRAME * CFrame.new(0, 0, -2.34) * CFrame.Angles(0.08, 0.11, 0),
		1.42,
		-0.13,
		accent
	)
	for _, side in { -1, 1 } do
		tether(
			active,
			FRAME:PointToWorldSpace(Vector3.new(side * 20, -14, -1)),
			Vector3.new(-side * 42, 4, -386),
			accent
		)
		tether(
			active,
			FRAME:PointToWorldSpace(Vector3.new(side * 25, -2, 1)),
			Vector3.new(-side * 48, 10, -405),
			VIOLET
		)
	end
end

return RiftVortex
