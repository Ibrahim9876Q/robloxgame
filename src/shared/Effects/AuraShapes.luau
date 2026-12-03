--!strict
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Types = require(script.Parent.Parent.Types)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)

local AuraShapes = {}

type Step = (elapsed: number) -> ()
type Circle = Geometry.Circle

local gold = Color3.fromRGB(255, 206, 94)
local flat = CFrame.identity
local upright = CFrame.Angles(math.pi * 0.5, 0, 0)

local function circle(
	pivot: BasePart,
	steps: { Step },
	color: ColorSequence,
	radius: number,
	plane: CFrame,
	dashes: number,
	speed: number,
	width: number,
	pulse: number
): Circle
	local ring = Geometry.circle(
		pivot,
		color,
		if dashes > 0 then dashes else 4,
		if dashes > 0 then 0.58 else 1,
		width,
		0.84
	)
	table.insert(steps, function(t)
		Geometry.resize(ring, radius + pulse * math.sin(t * 2.5), t * speed, plane)
	end)
	return ring
end

local function rays(
	pivot: BasePart,
	steps: { Step },
	color: ColorSequence,
	amount: number,
	center: Vector3,
	radius: number
)
	local tips: { Attachment } = table.create(amount * 2)
	for i = 1, amount do
		local inner = Fx.attach(pivot, Vector3.zero)
		local outer = Fx.attach(pivot, Vector3.zero)
		tips[i * 2 - 1] = inner
		tips[i * 2] = outer
		local ray = Fx.beam(inner, outer, color, 0.24, 0.025)
		ray.Transparency = NumberSequence.new(0.22, 1)
	end
	table.insert(steps, function(t)
		for i = 1, amount do
			local a = i * math.pi * 2 / amount + t * 0.26
			local direction = Vector3.new(math.cos(a), math.sin(a), 0)
			tips[i * 2 - 1].Position = center + direction * radius
			tips[i * 2].Position = center + direction * (radius + 0.55 + 0.25 * math.sin(t * 3 + i))
		end
	end)
end

local function lightning(
	pivot: BasePart,
	steps: { Step },
	color: ColorSequence,
	height: number,
	radius: number
)
	local a = Geometry.bolt(pivot, color, 5, 0.095)
	local b = Geometry.bolt(pivot, color, 4, 0.057)
	local rng = Random.new()
	local tick = -1
	table.insert(steps, function(t)
		local frame = math.floor(t * 8)
		if frame == tick then
			return
		end
		tick = frame
		local angle = rng:NextNumber(0, math.pi * 2)
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		Geometry.strike(
			a,
			Vector3.new(x, height * 0.15, z),
			Vector3.new(-z * 0.72, height, x * 0.72),
			0.55,
			rng
		)
		Geometry.strike(b, Vector3.new(-x, 0.28, -z), Vector3.new(z, height * 0.77, -x), 0.49, rng)
		for _, beam in b.strokes do
			beam.Enabled = frame % 3 ~= 0
		end
	end)
end

local function disc(pivot: BasePart, position: Vector3, radius: number, color: Color3)
	local part = Fx.part(
		"Umbra",
		Vector3.new(0.12, radius * 2, radius * 2),
		pivot.CFrame * CFrame.new(position) * CFrame.Angles(0, 0, math.pi * 0.5),
		color,
		0.07
	)
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.SmoothPlastic
	Fx.weld(part, pivot)
	part.Parent = pivot
end

local function eclipseRing(pivot: BasePart, height: number, corona: ColorSequence, steps: { Step })
	local umbra = Geometry.circle(pivot, ColorSequence.new(Color3.fromRGB(9, 4, 12)), 4, 1, 0.98, 1)
	local heat = Geometry.circle(pivot, corona, 4, 1, 0.9, 0.22)
	local rim = Geometry.circle(pivot, corona, 4, 1, 0.27, 0.97)
	local flames: { Attachment } = table.create(4)
	for _, beam in umbra.beams do
		beam.LightEmission = 0
	end
	for i = 1, 4 do
		local flame = Fx.attach(pivot, Vector3.zero)
		flames[i] = flame
		local embers = Fx.particles(
			flame,
			Fx.fire,
			corona,
			9,
			NumberRange.new(0.38, 0.65),
			NumberRange.new(1.1, 2.8),
			NumberSequence.new(0.92, 0.08)
		)
		embers.SpreadAngle = Vector2.new(24, 24)
		embers.LightEmission = 1
	end
	table.insert(steps, function(t)
		local center = pivot.CFrame:PointToWorldSpace(Vector3.new(0, height * 0.72, 0))
		local camera = Workspace.CurrentCamera
		local offset = if camera then camera.CFrame.Position - center else -pivot.CFrame.LookVector
		local toward = if offset.Magnitude > 0.01 then offset.Unit else -pivot.CFrame.LookVector
		local up = if math.abs(toward.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
		local outer = 4.8 + 0.09 * math.sin(t * 3)
		local backdrop = center - toward * 3.4
		local verticalRadius = outer * math.sqrt(math.max(0, 1 - toward.Y * toward.Y))
		local lift = math.max(0, pivot.Position.Y + verticalRadius + 0.2 - backdrop.Y)
		local plane = pivot.CFrame:ToObjectSpace(
			CFrame.lookAlong(backdrop + Vector3.yAxis * lift, toward, up)
		) * upright
		Geometry.resize(umbra, 4.32, 0, plane)
		Geometry.resize(heat, outer, t * 0.43, plane)
		Geometry.resize(rim, 4.8, -t * 0.26, plane)
		for i, flame in flames do
			local angle = t * 1.8 + i * math.pi * 0.5
			local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local position = radial * outer
			flame.CFrame = plane
				* CFrame.fromMatrix(position, Vector3.new(radial.Z, 0, -radial.X), radial)
		end
	end)
end

local function crystals(pivot: BasePart, color: Color3)
	for i = 1, 10 do
		local angle = i * math.pi / 5
		local height = if i % 3 == 0 then 0.88 else 0.46
		local c = CFrame.Angles(0, angle, 0)
			* CFrame.new(0, height * 0.4, 2.25)
			* CFrame.Angles(0.27, 0, math.pi / 4)
		local shard =
			Fx.part("Frost Crystal", Vector3.new(0.13, height, 0.17), pivot.CFrame * c, color, 0.24)
		Fx.weld(shard, pivot)
		shard.Parent = pivot
	end
end

local function ribbons(pivot: BasePart, timeline: { Step }, height: number)
	for side = -1, 1, 2 do
		for layer = 1, 3 do
			local a = Fx.attach(pivot, Vector3.new(side * 0.37, height * 0.54, 0.68))
			local b = Fx.attach(pivot, Vector3.zero)
			local ribbon = Fx.beam(a, b, Fx.rainbow, 0.29, 0.04)
			ribbon.Segments = 14
			ribbon.Brightness = 1
			ribbon.CurveSize0 = side * (1.3 + layer * 0.24)
			ribbon.CurveSize1 = -side * 1.85
			ribbon.Transparency = NumberSequence.new(0.15, 0.72)
			table.insert(timeline, function(t)
				b.Position = Vector3.new(
					side * (2.8 + layer * 0.51),
					height * 0.57 + layer * 0.68 + math.sin(t * 2 + layer) * 0.32,
					1.18
				)
			end)
		end
	end
end

local function petals(
	pivot: BasePart,
	steps: { Step },
	height: number,
	primary: Color3,
	secondary: Color3
)
	local leaves: { Part } = table.create(6)
	for i = 1, 6 do
		local leaf = Fx.part(
			"Orbiting Petal",
			Vector3.new(0.26, 0.075, 0.43),
			pivot.CFrame,
			primary:Lerp(secondary, (i % 3) * 0.4),
			0.15
		)
		leaf.Shape = Enum.PartType.Ball
		leaf.Parent = pivot
		leaves[i] = leaf
	end
	table.insert(steps, function(t)
		for i, leaf in leaves do
			local a = t * 1.17 + i * math.pi / 3
			leaf.CFrame = pivot.CFrame
				* CFrame.new(
					1.76 * math.cos(a),
					height * 0.44 + 0.29 * math.sin(a * 2),
					1.76 * math.sin(a)
				)
				* CFrame.Angles(a * 1.5, -a, 0.34)
		end
	end)
end

local function bubbles(pivot: BasePart, steps: { Step }, color: Color3)
	local beads: { Part } = table.create(6)
	for i = 1, 6 do
		local bead =
			Fx.part("Water Bubble", Vector3.one * (0.18 + i * 0.025), pivot.CFrame, color, 0.42)
		bead.Shape = Enum.PartType.Ball
		bead.Material = Enum.Material.Glass
		bead.Reflectance = 0.13
		bead.Parent = pivot
		beads[i] = bead
	end
	table.insert(steps, function(t)
		for i, bead in beads do
			local progress = (t * 0.6 + i / #beads) % 1
			local a = i * 2.39996 + progress * 1.2
			local radius = (1.88 - progress * 0.32) + 0.14 * math.sin(t * 2 + i)
			bead.CFrame = pivot.CFrame
				* CFrame.new(radius * math.cos(a), 0.23 + 3.35 * progress, radius * math.sin(a))
			bead.Transparency = 0.38 + progress ^ 4 * 0.62
		end
	end)
end

function AuraShapes.build(pivot: BasePart, title: Types.TitleDef, height: number, steps: { Step })
	local key = title.id
	local both = ColorSequence.new(title.primary, title.secondary)
	local ground = CFrame.new(0, 0.12, 0)
	if key == "verdant" then
		circle(pivot, steps, both, 1.8, ground, 8, 0.24, 0.065, 0.07)
		petals(pivot, steps, height, title.primary, title.secondary)
	elseif key == "tidecaller" then
		circle(pivot, steps, both, 2.05, ground, 0, 0.21, 0.13, 0.28)
		circle(pivot, steps, both, 2.55, ground, 0, -0.16, 0.06, -0.24)
		bubbles(pivot, steps, title.secondary)
	elseif key == "emberheart" then
		circle(pivot, steps, both, 1.85, ground, 10, -0.42, 0.1, 0.12)
	elseif key == "frostveil" then
		circle(pivot, steps, both, 2.25, ground, 0, 0.2, 0.07, 0)
		crystals(pivot, title.primary)
	elseif key == "stormborn" then
		lightning(pivot, steps, both, height * 1.36, 4.8)
		lightning(pivot, steps, ColorSequence.new(Fx.white, title.primary), height * 1.73, 5.6)
		circle(pivot, steps, both, 3.85, ground, 9, 0.7, 0.12, 0.24)
	elseif key == "duskweaver" then
		circle(pivot, steps, both, 2.3, ground, 8, -0.25, 0.08, 0.06)
	elseif key == "solaris" then
		local center = Vector3.new(0, height * 1.03, 1.3)
		circle(pivot, steps, both, 2.45, CFrame.new(center) * upright, 0, 0.28, 0.25, 0.13)
		rays(pivot, steps, both, 12, center, 2.45)
		circle(pivot, steps, both, 7.15, ground, 12, 0.41, 0.17, 0)
		circle(pivot, steps, both, 5.45, ground, 0, 0, 0.09, 0.27)
	elseif key == "voidtouched" then
		local cyan = ColorSequence.new(title.secondary, title.secondary:Lerp(Fx.white, 0.65))
		disc(pivot, Vector3.new(0, 0.12, 0), 1.38, title.primary)
		circle(pivot, steps, cyan, 1.46, ground, 0, 0.6, 0.19, 0.06)
		circle(
			pivot,
			steps,
			cyan,
			7.7,
			ground * CFrame.Angles(0.12, 0, -0.12),
			8,
			-1.03,
			0.13,
			0.18
		)
		circle(pivot, steps, cyan, 2.09, ground, 6, 0.78, 0.08, -0.15)
	elseif key == "starforged" then
		circle(
			pivot,
			steps,
			both,
			7.65,
			ground * CFrame.Angles(-0.13, 0, 0.18),
			11,
			-0.43,
			0.09,
			0.16
		)
		circle(
			pivot,
			steps,
			both,
			5.32,
			CFrame.new(0, 2.3, 0) * CFrame.Angles(0.3, 0.4, -0.55),
			8,
			0.38,
			0.07,
			0.12
		)
	elseif key == "eclipse" then
		local corona = ColorSequence.new(title.primary, Color3.fromRGB(255, 156, 63))
		eclipseRing(pivot, height, corona, steps)
		circle(pivot, steps, corona, 7.6, ground, 14, 0.39, 0.2, 0)
		lightning(pivot, steps, corona, height * 1.85, 5.2)
	elseif key == "celestial_crown" then
		local crown = CFrame.new(0, height + 0.17, 0)
		circle(pivot, steps, Fx.rainbow, 1.22, crown, 0, 0.46, 0.15, 0.06)
		circle(pivot, steps, Fx.rainbow, 1.54, crown * CFrame.new(0, 0.33, 0), 9, -0.55, 0.21, 0.15)
		circle(pivot, steps, ColorSequence.new(gold), 8.45, ground, 15, 0.37, 0.18, 0)
		ribbons(pivot, steps, height)
	elseif key == "primordial" then
		for i, tier in Config.EssenceTiers do
			local angle = i * math.pi * 2 / #Config.EssenceTiers
			local palette = if tier.index == 9
				then Fx.rainbow
				else ColorSequence.new(tier.color, tier.accent)
			local base = Fx.attach(pivot, Vector3.zero)
			local tip = Fx.attach(pivot, Vector3.zero)
			local beam = Fx.beam(base, tip, palette, 0.66, 0.08)
			beam.CurveSize0 = 8.4
			beam.CurveSize1 = -8.8
			beam.Segments = 18
			beam.Brightness = 1.2
			beam.Transparency = NumberSequence.new(0.17, 0.9)
			table.insert(steps, function(t)
				local theta = angle + t * 0.95
				local top = theta + 2.4
				base.CFrame = CFrame.fromMatrix(
					Vector3.new(6.1 * math.cos(theta), 0.28, 6.1 * math.sin(theta)),
					Vector3.new(-math.sin(theta), 0, math.cos(theta)),
					Vector3.yAxis
				)
				tip.CFrame = CFrame.fromMatrix(
					Vector3.new(
						4.55 * math.cos(top),
						height + 13.6 + 1.8 * math.sin(t * 2.3 + angle),
						4.55 * math.sin(top)
					),
					Vector3.new(math.sin(top), 0, -math.cos(top)),
					Vector3.yAxis
				)
			end)
		end
		circle(pivot, steps, Fx.rainbow, 7.8, ground, 0, -0.4, 0.28, 0.25)
		circle(pivot, steps, Fx.rainbow, 10.5, ground, 15, 0.51, 0.21, 0.52)
		local pulse = Geometry.circle(pivot, Fx.rainbow, 4, 1, 0.16, 0.72)
		local fades: { NumberSequence } = table.create(12)
		for i = 1, 12 do
			fades[i] = NumberSequence.new(0.22 + i * 0.064)
		end
		table.insert(steps, function(t)
			local progress = (t * 0.62) % 1
			Geometry.resize(pulse, 4.9 + 10 * progress, 0, flat)
			for _, beam in pulse.beams do
				beam.Transparency = fades[math.floor(progress * 12) + 1]
			end
		end)
	end
end

return AuraShapes
