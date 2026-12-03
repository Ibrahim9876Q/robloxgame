--!strict
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local Ambient = {}
local fullTurn = math.pi * 2

local function floorOf(position: Vector3): Vector3
	local world = Workspace:FindFirstChild("World")
	local geometry = world and world:FindFirstChild("Geometry")
	if not geometry then
		return position
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { geometry, Workspace.Terrain }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local hit = Workspace:Raycast(position + Vector3.yAxis * 3, -Vector3.yAxis * 6, params)
	return if hit then hit.Position + Vector3.yAxis * 0.13 else position
end

local function above(part: BasePart): CFrame
	local half = part.Size * 0.5
	local height = math.abs(part.CFrame.RightVector.Y) * half.X
		+ math.abs(part.CFrame.UpVector.Y) * half.Y
		+ math.abs(part.CFrame.LookVector.Y) * half.Z
	return CFrame.new(floorOf(part.Position + Vector3.new(0, height + 0.09, 0)))
end

local function rim(
	pivot: BasePart,
	corners: { Vector3 },
	color: ColorSequence,
	width: number,
	transparency: number
)
	local mask = NumberSequence.new(transparency)
	local points: { Attachment } = table.create(#corners)
	for i, corner in corners do
		points[i] = Fx.attach(pivot, corner)
	end
	for i, point in points do
		local beam = Fx.beam(point, points[i % #points + 1], color, width, width)
		beam.Transparency = mask
		beam.Segments = 2
	end
end

local function motes(
	parent: Instance,
	palette: ColorSequence,
	rate: number,
	speed: number,
	size: number,
	life: number
): ParticleEmitter
	local emitter = Fx.particles(
		parent,
		Fx.spark,
		palette,
		rate,
		NumberRange.new(life * 0.64, life),
		NumberRange.new(speed * 0.42, speed),
		NumberSequence.new(size, size * 0.15)
	)
	emitter.SpreadAngle = Vector2.new(32, 32)
	emitter.Acceleration = Vector3.new(0, 0.58, 0)
	return emitter
end

local function circle(
	pivot: BasePart,
	palette: ColorSequence,
	radius: number,
	width: number,
	opacity: number
): Geometry.Circle
	local ring = Geometry.circle(pivot, palette, 4, 1, width, opacity)
	Geometry.resize(ring, radius, 0, CFrame.identity)
	return ring
end

function Ambient.field(anchor: BasePart, color: Color3, reduced: boolean): Part
	local level = anchor.CFrame:PointToWorldSpace(Vector3.new(0, anchor.Size.Y * 0.5 + 0.11, 0))
	local pivot =
		Fx.pivot("FieldRimVFX", CFrame.new(floorOf(level)) * anchor.CFrame.Rotation, anchor)
	local palette = ColorSequence.new(color, color:Lerp(Fx.white, 0.52))
	local x, z = anchor.Size.X * 0.5 - 1.25, anchor.Size.Z * 0.5 - 1.25
	local cut = math.min(x, z) * 0.32
	local corners = {
		Vector3.new(x - cut, 0, -z),
		Vector3.new(x, 0, -z + cut),
		Vector3.new(x, 0, z - cut),
		Vector3.new(x - cut, 0, z),
		Vector3.new(-x + cut, 0, z),
		Vector3.new(-x, 0, z - cut),
		Vector3.new(-x, 0, -z + cut),
		Vector3.new(-x + cut, 0, -z),
	}
	rim(pivot, corners, palette, if reduced then 0.11 else 0.26, if reduced then 0.68 else 0.25)
	for i = 1, #corners, if reduced then 4 else 1 do
		local from = corners[i]
		local to = corners[i % #corners + 1]
		for j = 1, if reduced or (to - from).Magnitude < 19 then 1 else 3 do
			local point = from:Lerp(to, if j == 1 then 0.5 elseif j == 2 then 0.22 else 0.78)
			local star =
				motes(Fx.attach(pivot, point), palette, if reduced then 1 else 3, 4.4, 0.54, 2.35)
			if not reduced then
				Textures.bind(star, "star")
			end
		end
	end
	return pivot
end

local function rangeOfPad(anchor: BasePart): number
	return math.min(15, math.max(anchor.Size.X, anchor.Size.Z, anchor.Size.Y) * 0.46)
end

local function glyph(pivot: BasePart, color: Color3, size: number): Attachment
	local attachment = Fx.attach(pivot, Vector3.zero)
	local sign = Instance.new("BillboardGui")
	sign.Name = "RuneSigil"
	sign.Size = UDim2.fromScale(size, size)
	sign.MaxDistance = 120
	sign.LightInfluence = 0
	sign.Parent = attachment
	local shape = Instance.new("Frame")
	shape.BackgroundColor3 = color
	shape.BackgroundTransparency = 0.77
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromScale(0.5, 0.5)
	shape.Size = UDim2.fromScale(0.55, 0.55)
	shape.Rotation = 45
	shape.Parent = sign
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 1.3
	stroke.Parent = shape
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.5)
	line.Size = UDim2.fromScale(0.09, 0.7)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Fx.white:Lerp(color, 0.35)
	line.Parent = shape
	return attachment
end

function Ambient.rune(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("RuneVortexVFX", above(anchor), anchor)
	local palette = ColorSequence.new(color, Color3.fromRGB(121, 255, 222))
	local radius = rangeOfPad(anchor)
	local ring = circle(pivot, palette, radius, 0.19, 0.8)
	motes(pivot, palette, if reduced then 8 else 23, 5.6, 0.51, 1.48)
	if reduced then
		return pivot
	end
	local seal = Sigil.canvas(pivot, radius * 2.1, CFrame.new(0, 0.04, 0))
	Sigil.image(seal, "glow", color, 0.92, 0.56, 1)
	Sigil.spin(Sigil.image(seal, "rune", Color3.fromRGB(143, 255, 219), 0.91, 0.15, 2), 27)
	Sigil.spin(Sigil.image(seal, "vortex", color, 0.69, 0.22, 3), -8)
	Fx.light(pivot, color, 27, 2.65)
	local inner = Geometry.circle(pivot, palette, 11, 0.56, 0.14, 0.82)
	local crown = Geometry.circle(pivot, palette, 8, 0.63, 0.19, 0.66)
	local glyphs: { Attachment } = table.create(8)
	local streamers: { Attachment } = table.create(8)
	for i = 1, 8 do
		glyphs[i] = glyph(pivot, color, if i % 2 == 0 then 1.08 else 0.79)
	end
	for i = 1, 4 do
		local floor = Fx.attach(pivot, Vector3.zero)
		local apex = Fx.attach(pivot, Vector3.zero)
		streamers[i * 2 - 1] = floor
		streamers[i * 2] = apex
		local stream = Fx.beam(floor, apex, palette, 1.65, 0.13)
		stream.CurveSize0 = radius * 0.53
		stream.CurveSize1 = -radius * 0.57
		stream.Segments = 15
		stream.Transparency = NumberSequence.new(0.26, 0.98)
		Textures.bind(stream, "ray")
		stream.TextureSpeed = 0
		local stars = motes(floor, palette, 8, 6.7, 0.64, 1.65)
		Textures.bind(stars, "star")
	end
	Motion.watch(pivot, 24, function(t)
		Geometry.resize(ring, radius + math.sin(t * 1.85) * 0.26, 0, CFrame.identity)
		Geometry.resize(inner, radius * 0.72, t * 0.52, CFrame.new(0, 0.22, 0))
		Geometry.resize(
			crown,
			radius * 0.47,
			-t * 0.78,
			CFrame.new(0, 1.32, 0) * CFrame.Angles(0.16, 0, -0.12)
		)
		for i, sigil in glyphs do
			local a = t * (if i % 2 < 1 then -0.43 else 0.5) + i * math.pi / 4
			local r = radius * (if i % 2 < 1 then 0.76 else 0.52)
			sigil.Position = Vector3.new(
				math.cos(a) * r,
				1.2 + math.sin(a * 2) * 0.4 + (i % 2) * 1.4,
				math.sin(a) * r
			)
		end
		for i = 1, 4 do
			local a = t * 1.28 + i * fullTurn / 4
			local b = a + 2.35
			streamers[2 * i - 1].CFrame = CFrame.fromMatrix(
				Vector3.new(math.cos(a) * radius * 0.58, 0.16, math.sin(a) * radius * 0.58),
				Vector3.new(-math.sin(a), 0, math.cos(a)),
				Vector3.yAxis
			)
			streamers[2 * i].CFrame = CFrame.fromMatrix(
				Vector3.new(math.cos(b) * 1.6, 10.3 + math.sin(a) * 1.7, math.sin(b) * 1.6),
				Vector3.new(math.sin(b), 0, -math.cos(b)),
				Vector3.yAxis
			)
		end
	end)
	return pivot
end

function Ambient.energy(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("EnergyChargeVFX", above(anchor), anchor)
	local palette = ColorSequence.new(Fx.white:Lerp(color, 0.45), color)
	local radius = rangeOfPad(anchor)
	circle(pivot, palette, radius, 0.2, 0.8)
	local charged = motes(pivot, palette, if reduced then 8 else 21, 7.2, 0.49, 1.18)
	charged.SpreadAngle = Vector2.new(74, 74)
	if reduced then
		return pivot
	end
	Textures.bind(charged, "star")
	local seal = Sigil.canvas(pivot, 2.02 * radius, CFrame.new(0, 0.04, 0))
	Sigil.image(seal, "glow", color, 0.82, 0.52, 1)
	Sigil.spin(Sigil.image(seal, "rune", color, 0.83, 0.21, 2), -19)
	local bolts: { Geometry.Bolt } = table.create(4)
	for i = 1, 4 do
		bolts[i] = Geometry.bolt(pivot, palette, 6, 0.24 - i * 0.025)
	end
	local dashes = Geometry.circle(pivot, palette, 12, 0.34, 0.12, 0.95)
	local light = Fx.light(pivot, color, 25, 2.3)
	local rng = Random.new()
	local lastStrike = 0
	Motion.watch(pivot, 24, function(t)
		Geometry.resize(dashes, radius * 0.77, -t * 0.42, CFrame.new(0, 0.35, 0))
		light.Brightness = 1.4 + 0.75 * (0.5 + 0.5 * math.sin(t * 15))
		if t >= lastStrike then
			lastStrike = t + 0.095
			for i, bolt in bolts do
				local angle = rng:NextNumber(0, fullTurn)
				local from = Vector3.new(
					math.cos(angle) * radius * 0.87,
					0.21,
					math.sin(angle) * radius * 0.87
				)
				local to = Vector3.new(
					math.cos(angle + i * 1.9) * radius * 0.55,
					rng:NextNumber(3.2, 8.8),
					math.sin(angle + i * 1.9) * radius * 0.55
				)
				Geometry.strike(bolt, from, to, 0.88, rng)
				local enabled = rng:NextNumber() >= 0.22
				for _, segment in bolt.strokes do
					segment.Enabled = enabled
				end
			end
		end
	end)
	return pivot
end

local function pillar(
	pivot: BasePart,
	palette: ColorSequence,
	width: number,
	height: number,
	reduced: boolean
)
	local base = Fx.attach(pivot, Vector3.zero)
	local tip = Fx.attach(pivot, Vector3.new(0, height, 0))
	local beam = Fx.beam(base, tip, palette, width, width * 0.5)
	beam.Transparency = NumberSequence.new(0.26, 1)
	Textures.bind(beam, "ray")
	beam.TextureSpeed = 0
	if not reduced then
		local core = Fx.beam(base, tip, ColorSequence.new(Fx.white), width * 0.23, 0)
		core.Transparency = NumberSequence.new(0.18, 1)
		local halo = Fx.beam(base, tip, palette, width * 1.8, width * 0.36)
		Textures.bind(halo, "ray")
		halo.TextureSpeed = 0
		halo.Transparency = NumberSequence.new(0.67, 1)
		Fx.tween(
			beam,
			TweenInfo.new(1.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{
				Width0 = width * 1.29,
				Width1 = width * 0.24,
			}
		)
	end
end

function Ambient.shrine(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("TitleShrineVFX", above(anchor), anchor)
	local palette = ColorSequence.new(color, Color3.fromRGB(157, 88, 255))
	local radius = math.clamp(rangeOfPad(anchor), 5.5, 7)
	pillar(pivot, palette, radius * 0.72, 14, reduced)
	local rising = motes(pivot, palette, if reduced then 6 else 24, 8.3, 0.75, 2.15)
	circle(pivot, palette, radius, 0.11, 0.68)
	if not reduced then
		Textures.bind(rising, "star")
		local beacon = Fx.pivot("ShrineRoofBeacon", pivot.CFrame * CFrame.new(0, 27, 0), pivot)
		pillar(beacon, palette, 3.45, 21.5, false)
		local skySparks = motes(beacon, palette, 11, 9.3, 0.7, 1.65)
		Textures.bind(skySparks, "star")
		local seal = Sigil.canvas(pivot, radius * 2.45, CFrame.new(0, 0.04, 0))
		Sigil.image(seal, "glow", color, 0.95, 0.4, 1)
		Sigil.spin(Sigil.image(seal, "rune", color:Lerp(Fx.white, 0.24), 0.87, 0.15, 2), 16)
		Sigil.spin(Sigil.image(seal, "vortex", color, 0.67, 0.41, 3), -9)
		local outer = Geometry.circle(pivot, palette, 12, 0.46, 0.15, 0.82)
		Fx.light(pivot, color, 20, 2.1)
		Motion.watch(pivot, 22, function(t)
			Geometry.resize(outer, radius * 1.19, t * 0.29, CFrame.new(0, 0.22, 0))
		end)
	end
	return pivot
end

function Ambient.ascend(anchor: BasePart, color: Color3, reduced: boolean): Part
	local floorY = -anchor.Size.Y / 2 - 0.85
	local center = anchor.CFrame:PointToWorldSpace(Vector3.new(0, floorY, -4.8))
	local pivot = Fx.pivot("AscensionAltarVFX", CFrame.new(floorOf(center)), anchor)
	local palette = ColorSequence.new(Fx.white:Lerp(color, 0.58), color)
	circle(pivot, palette, 2.36, 0.13, 0.72)
	pillar(pivot, palette, 2.6, 13.8, reduced)
	motes(pivot, palette, if reduced then 4 else 11, 3.6, 0.49, 1.65)
	if not reduced then
		local seal = Sigil.canvas(pivot, 9.8, CFrame.new(0, 0.08, 0))
		Sigil.image(seal, "glow", color, 0.9, 0.62, 1)
		Sigil.spin(Sigil.image(seal, "rune", color, 0.82, 0.18, 2), -18)
		local outer = Geometry.circle(pivot, palette, 8, 0.55, 0.09, 0.85)
		Fx.light(pivot, color, 12, 1.4)
		Motion.watch(pivot, 22, function(t)
			Geometry.resize(
				outer,
				2.86 + math.sin(t * 1.65) * 0.11,
				-t * 0.58,
				CFrame.new(0, 0.08, 0)
			)
		end)
	end
	return pivot
end

Ambient.barrier = require(script.Parent.Barrier)

return Ambient
