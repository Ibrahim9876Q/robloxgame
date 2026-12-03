--!strict
local Debris = game:GetService("Debris")

local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)

local WorldSpectacle = {}
local rng = Random.new()
local cyan = Color3.fromRGB(76, 218, 255)
local flame = Color3.fromRGB(255, 99, 27)
local violet = Color3.fromRGB(148, 77, 255)

local function meteor(parent: BasePart, origin: Vector3, color: Color3, falling: boolean)
	local start = os.clock()
	local duration = if falling then 2.4 else 3.1
	local offset = if falling then Vector3.new(76, -230, -26) else Vector3.new(335, -48, 76)
	local unit = offset.Unit
	local frame = CFrame.lookAt(origin, origin + unit)
	local fire = Cosmos.orb(
		parent,
		if falling then "MeteorFireball" else "SkyComet",
		frame,
		if falling then 4.2 else 3.15,
		color:Lerp(Fx.white, 0.64),
		0.02
	)
	local trim = Cosmos.orb(fire, "PlasmaMantle", frame, if falling then 6.6 else 4.65, color, 0.62)
	Fx.weld(trim, fire)
	Cosmos.trail(
		fire,
		ColorSequence.new(color, color:Lerp(Fx.white, 0.27)),
		if falling then 8.4 else 6.6,
		0.78
	)
	Cosmos.trail(fire, ColorSequence.new(Fx.white, color), if falling then 3.15 else 2.4, 0.58)
	local back = Fx.attach(fire, Vector3.zero)
	local trail = Fx.particles(
		back,
		if falling then Fx.fire else Fx.spark,
		ColorSequence.new(color, Fx.white),
		if falling then 14 else 9,
		NumberRange.new(0.21, 0.48),
		NumberRange.new(1.5, 7.5),
		NumberSequence.new(if falling then 4.5 else 1.4, 0)
	)
	trail.SpreadAngle = Vector2.new(110, 110)
	trail.EmissionDirection = Enum.NormalId.Back
	Debris:AddItem(fire, duration)
	Motion.watch(fire, 36, function(t)
		local p = math.clamp((t - start) / duration, 0, 1)
		local position = origin + offset * (p ^ (if falling then 1.42 else 1.0))
		fire.CFrame = CFrame.lookAt(position, position + unit)
	end)
end

function WorldSpectacle.sky(anchor: BasePart, color: Color3, reduced: boolean): Part
	local floor = anchor.Position - Vector3.yAxis * (if anchor.Name == "pale_hollow" then 0 else 27)
	local pivot = Fx.pivot("SkySpectacle", CFrame.new(floor), anchor)
	local hues = ColorSequence.new(color:Lerp(cyan, 0.32), Fx.white)
	local isVoid = anchor.Name == "void_singularity"
	local orb = Cosmos.orb(
		pivot,
		"StormOrb",
		pivot.CFrame,
		if isVoid then 0.1 else 2.35,
		color:Lerp(Fx.white, 0.36),
		if isVoid then 1 else 0.04
	)
	local aura = Cosmos.orb(
		pivot,
		"StormHalo",
		pivot.CFrame,
		4.15,
		color,
		if reduced or isVoid then 1 else 0.78
	)
	local bolts: { Geometry.Bolt } = {}
	if not reduced and not isVoid then
		for i = 1, 3 do
			bolts[i] = Geometry.bolt(orb, hues, 4, 0.13 + i * 0.04)
		end
		Cosmos.trail(orb, ColorSequence.new(color, cyan), 1.64, 0.59)
	end
	local nextBolt, nextComet, nextMeteor = 0, os.clock() + 1.25, os.clock() + 3.8
	Motion.watch(pivot, if reduced then 12 else 24, function(t)
		local angle = t * 0.47
		local r = if reduced then 21 else 37
		local position = floor
			+ Vector3.new(math.cos(angle) * r, 33 + math.sin(t * 1.19) * 8, math.sin(angle) * r)
		orb.CFrame, aura.CFrame = CFrame.new(position), CFrame.new(position)
		if t > nextBolt then
			nextBolt = t + 0.1
			for _, bolt in bolts do
				local ray = Vector3.new(
					rng:NextNumber(-1, 1),
					rng:NextNumber(-0.8, 0.9),
					rng:NextNumber(-1, 1)
				) * 5.7
				Geometry.strike(bolt, Vector3.zero, ray, 1.33, rng)
				local enabled = rng:NextNumber() > 0.19
				for _, beam in bolt.strokes do
					beam.Enabled = enabled
				end
			end
		end
		if reduced then
			return
		end
		if t >= nextComet then
			nextComet = t + rng:NextNumber(10.5, 16.0)
			meteor(
				pivot,
				floor + Vector3.new(-166, rng:NextNumber(75, 125), rng:NextNumber(-150, -85)),
				color:Lerp(cyan, 0.49),
				false
			)
		end
		if t >= nextMeteor then
			nextMeteor = t + rng:NextNumber(12, 17)
			meteor(
				pivot,
				floor
					+ Vector3.new(
						rng:NextNumber(-150, -95),
						rng:NextNumber(55, 103),
						rng:NextNumber(50, 140)
					),
				flame,
				true
			)
		end
	end)
	return pivot
end

function WorldSpectacle.dome(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot =
		Fx.pivot("ActivityContainment", CFrame.new(anchor.Position + Vector3.yAxis * 0.48), anchor)
	local range = math.max(anchor.Size.X, anchor.Size.Z, anchor.Size.Y) * 0.51
	local radius = math.clamp(range, 6.4, 13.5)
	local colors = ColorSequence.new(color, color:Lerp(Fx.white, 0.6))
	local rim = Geometry.circle(pivot, colors, 4, 1, 0.19, 0.73)
	Geometry.resize(rim, radius, 0, CFrame.identity)
	local spinner = Geometry.circle(pivot, colors, 8, 0.39, 0.25, 0.81)
	local dome = Cosmos.orb(
		pivot,
		"ContainmentShell",
		pivot.CFrame,
		radius * 2,
		color,
		if reduced then 1 else 0.94
	)
	dome.Material = Enum.Material.ForceField
	local arcs: { Geometry.Circle } = {}
	if not reduced then
		for i = 1, 3 do
			arcs[i] = Cosmos.arc(pivot, colors, 0.5, 0.72)
		end
	end
	Motion.watch(pivot, if reduced then 12 else 22, function(t)
		Geometry.resize(spinner, radius * 0.92, t * 0.69, CFrame.new(0, 0.14, 0))
		for i, arc in arcs do
			local angle = t * 0.35 + i * math.pi / 3
			Cosmos.sweep(
				arc,
				radius * 0.96,
				-0.11,
				CFrame.Angles(0, angle, 0)
					* CFrame.Angles(-math.pi / 2 + 0.14 * math.sin(t + i), 0, 0),
				0.23
			)
		end
	end)
	return pivot
end

function WorldSpectacle.voidOrb(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("SingularityPlasma", CFrame.new(anchor.Position), anchor)
	local palette = ColorSequence.new(color:Lerp(violet, 0.66), color:Lerp(Fx.white, 0.64))
	local halo = Cosmos.orb(pivot, "IonizedHorizon", pivot.CFrame, 22.1, violet, 0.85)
	halo.Material = Enum.Material.ForceField
	local spiral = Cosmos.arc(pivot, palette, 0.75, 0.82)
	local bolts: { Geometry.Bolt } = {}
	if not reduced then
		for i = 1, 3 do
			bolts[i] = Geometry.bolt(pivot, palette, 5, 0.21)
		end
	end
	local nextStrike = 0
	Motion.watch(pivot, if reduced then 14 else 25, function(t)
		local plane = CFrame.Angles(0.28, t * 0.4, -0.21)
		Cosmos.sweep(spiral, 13.3, -t * 1.8, plane, 1.65)
		if t < nextStrike then
			return
		end
		nextStrike = t + 0.115
		for i, bolt in bolts do
			local a = t * 0.35 + i * 2.094 + rng:NextNumber(-0.5, 0.5)
			Geometry.strike(
				bolt,
				plane:PointToWorldSpace(Vector3.new(math.cos(a) * 9.4, 3, math.sin(a) * 9.4)),
				plane:PointToWorldSpace(
					Vector3.new(math.cos(a + 0.68) * 17.5, -1, math.sin(a + 0.68) * 17.5)
				),
				1.4,
				rng
			)
		end
	end)
	return pivot
end

function WorldSpectacle.board(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("BoardFrameLight", anchor.CFrame, anchor)
	local colors = ColorSequence.new(color, color:Lerp(Fx.white, 0.77))
	local x, y, z = anchor.Size.X * 0.52, anchor.Size.Y * 0.53, -anchor.Size.Z * 0.57
	local corners = {
		Vector3.new(-x, -y, z),
		Vector3.new(-x, y, z),
		Vector3.new(x, y, z),
		Vector3.new(x, -y, z),
	}
	local head = Fx.attach(pivot, corners[1])
	local tail = Fx.attach(pivot, corners[1])
	local sweep = Fx.beam(head, tail, colors, 0.11, 0.36)
	sweep.Transparency = NumberSequence.new(0.96, 0.05)
	sweep.Segments = 1
	local ground = Fx.pivot(
		"BoardSeal",
		CFrame.new(anchor.CFrame:PointToWorldSpace(Vector3.new(0, -y - 0.54, z - 3.8))),
		pivot
	)
	local ring = Geometry.circle(ground, colors, 8, 0.43, 0.13, 0.68)
	if not reduced then
		local canvas = Sigil.canvas(ground, 9.7, CFrame.new(0, 0.03, 0))
		Sigil.spin(Sigil.image(canvas, "rune", color, 0.97, 0.49, 2), 22)
		local dust = Fx.particles(
			ground,
			Fx.spark,
			colors,
			4,
			NumberRange.new(0.69, 1.52),
			NumberRange.new(0.6, 2.1),
			NumberSequence.new(0.35, 0)
		)
		dust.SpreadAngle = Vector2.new(70, 70)
	end
	local seed = anchor.Position.X * 0.016
	Motion.watch(pivot, if reduced then 14 else 27, function(t)
		local phase = (t * 0.8 + seed) % 4
		local i = math.floor(phase) + 1
		local from, to = corners[i], corners[i % 4 + 1]
		local u = phase % 1
		head.Position = from:Lerp(to, math.max(0, u - 0.39))
		tail.Position = from:Lerp(to, u)
		Geometry.resize(ring, 3.6 + 0.18 * math.sin(t * 2), -t * 0.35, CFrame.identity)
	end)
	return pivot
end

return WorldSpectacle
