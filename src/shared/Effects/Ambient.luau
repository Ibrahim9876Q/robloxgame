--!strict
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local Ambient = {}
local fullTurn = math.pi * 2

local function above(part: BasePart): CFrame
	local half = part.Size * 0.5
	local height = math.abs(part.CFrame.RightVector.Y) * half.X
		+ math.abs(part.CFrame.UpVector.Y) * half.Y
		+ math.abs(part.CFrame.LookVector.Y) * half.Z
	return CFrame.new(part.Position + Vector3.new(0, height + 0.09, 0))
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
	local pivot = Fx.pivot(
		"FieldRimVFX",
		anchor.CFrame * CFrame.new(0, anchor.Size.Y * 0.5 + 0.11, 0),
		anchor
	)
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
	rim(pivot, corners, palette, if reduced then 0.105 else 0.17, if reduced then 0.68 else 0.31)
	for i = 1, #corners, if reduced then 4 else 2 do
		local point = corners[i]:Lerp(corners[i % #corners + 1], 0.5)
		motes(Fx.attach(pivot, point), palette, if reduced then 2 else 4, 4.4, 0.33, 2.4)
	end
	return pivot
end

local function rangeOfPad(anchor: BasePart): number
	return math.min(9, math.max(anchor.Size.X, anchor.Size.Z, anchor.Size.Y) * 0.46)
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
	Fx.light(pivot, color, 17, 1.7)
	local inner = Geometry.circle(pivot, palette, 11, 0.56, 0.14, 0.82)
	local crown = Geometry.circle(pivot, palette, 8, 0.63, 0.19, 0.66)
	local glyphs: { Attachment } = table.create(8)
	local streamers: { Attachment } = table.create(6)
	for i = 1, 8 do
		glyphs[i] = glyph(pivot, color, if i % 2 == 0 then 1.08 else 0.79)
	end
	for i = 1, 3 do
		local floor = Fx.attach(pivot, Vector3.zero)
		local apex = Fx.attach(pivot, Vector3.zero)
		streamers[i * 2 - 1] = floor
		streamers[i * 2] = apex
		local stream = Fx.beam(floor, apex, palette, 0.76, 0.09)
		stream.CurveSize0 = 4.2
		stream.CurveSize1 = -3.2
		stream.Transparency = NumberSequence.new(0.49, 0.98)
		motes(floor, palette, 6, 4.4, 0.28, 1.25)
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
		for i = 1, 3 do
			local a = t * 1.28 + i * fullTurn / 3
			streamers[2 * i - 1].Position =
				Vector3.new(math.cos(a) * radius * 0.6, 0.16, math.sin(a) * radius * 0.6)
			streamers[2 * i].Position = Vector3.new(
				math.cos(a + 2.35) * 0.8,
				5.4 + math.sin(a) * 0.7,
				math.sin(a + 2.35) * 0.8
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
	local bolts: { Geometry.Bolt } = table.create(3)
	for i = 1, 3 do
		bolts[i] = Geometry.bolt(pivot, palette, 5, 0.13 - i * 0.017)
	end
	local dashes = Geometry.circle(pivot, palette, 12, 0.34, 0.12, 0.95)
	local light = Fx.light(pivot, color, 18, 2)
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
					rng:NextNumber(1.6, 4.2),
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
	beam.Transparency = NumberSequence.new(0.46, 1)
	if not reduced then
		local core = Fx.beam(base, tip, ColorSequence.new(Fx.white), width * 0.23, 0)
		core.Transparency = NumberSequence.new(0.27, 1)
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
	local radius = math.min(7, rangeOfPad(anchor))
	pillar(pivot, palette, radius * 0.68, 16, reduced)
	motes(pivot, palette, if reduced then 6 else 19, 6.3, 0.54, 2.15)
	circle(pivot, palette, radius, 0.11, 0.68)
	if not reduced then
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
	local pivot = Fx.pivot("AscensionAltarVFX", anchor.CFrame * CFrame.new(0, floorY, -2.4), anchor)
	local palette = ColorSequence.new(Fx.white:Lerp(color, 0.58), color)
	circle(pivot, palette, 2.36, 0.13, 0.72)
	pillar(pivot, palette, 1.6, 5.8, reduced)
	motes(pivot, palette, if reduced then 4 else 11, 3.6, 0.49, 1.65)
	if not reduced then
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

function Ambient.barrier(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("BarrierShimmerVFX", anchor.CFrame, anchor)
	local palette = ColorSequence.new(color:Lerp(Fx.white, 0.63), color)
	local half = anchor.Size * 0.5
	local face = -half.Z - 0.09
	for _, z in { face, -face } do
		rim(pivot, {
			Vector3.new(-half.X, -half.Y, z),
			Vector3.new(half.X, -half.Y, z),
			Vector3.new(half.X, half.Y, z),
			Vector3.new(-half.X, half.Y, z),
		}, palette, if reduced then 0.095 else 0.19, 0.24)
	end
	if reduced then
		return pivot
	end
	local a = Fx.attach(pivot, Vector3.zero)
	local b = Fx.attach(pivot, Vector3.zero)
	local c = Fx.attach(pivot, Vector3.zero)
	local d = Fx.attach(pivot, Vector3.zero)
	for _, sweep in { Fx.beam(a, b, palette, 0.78, 0.78), Fx.beam(c, d, palette, 0.78, 0.78) } do
		sweep.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.5),
			NumberSequenceKeypoint.new(0.75, 0.36),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	local dust = motes(Fx.attach(pivot, Vector3.new(0, -half.Y, face)), palette, 9, 4.9, 0.28, 1.5)
	dust.SpreadAngle = Vector2.new(55, 55)
	Motion.watch(pivot, 24, function(t)
		local y = ((t * 0.33) % 1) * half.Y * 2 - half.Y
		a.Position = Vector3.new(-half.X, y, face)
		b.Position = Vector3.new(half.X, y, face)
		c.Position = Vector3.new(-half.X, y, -face)
		d.Position = Vector3.new(half.X, y, -face)
	end)
	return pivot
end

return Ambient
