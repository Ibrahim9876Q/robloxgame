--!strict
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local IslandSky = require(script.Parent.IslandSky)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)

local WorldSpectacle = {}
local rng = Random.new()
local violet = Color3.fromRGB(148, 77, 255)

WorldSpectacle.sky = IslandSky.build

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
	local outer = Cosmos.arc(pivot, palette, 0.68, 0.85)
	local inner = Geometry.circle(pivot, palette, 4, 0.92, 1.15, 0.9)
	local bolts: { Geometry.Bolt } = {}
	if not reduced then
		for i = 1, 3 do
			bolts[i] = Geometry.bolt(pivot, palette, 5, 0.72)
		end
	end
	local nextStrike = 0
	Motion.watch(pivot, if reduced then 14 else 25, function(t)
		local plane = CFrame.Angles(0.28, t * 0.4, -0.21)
		Cosmos.sweep(spiral, 13.3, -t * 1.8, plane, 2.65)
		Cosmos.sweep(outer, 21.8, t * 1.3, CFrame.Angles(-0.37, -t * 0.26, 0.43), 2.34)
		Geometry.resize(inner, 16.4, -t * 0.45, plane)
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
					Vector3.new(math.cos(a + 0.68) * 24, -4, math.sin(a + 0.68) * 24)
				),
				2.35,
				rng
			)
		end
	end)
	return pivot
end

function WorldSpectacle.board(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("BoardFrameLight", anchor.CFrame, anchor)
	local colors = ColorSequence.new(color, color:Lerp(Fx.white, 0.83))
	local x, y, z = anchor.Size.X * 0.53, anchor.Size.Y * 0.53, -anchor.Size.Z * 1.44
	local corners = {
		Vector3.new(-x, -y, z),
		Vector3.new(-x, y, z),
		Vector3.new(x, y, z),
		Vector3.new(x, -y, z),
	}
	local head = Fx.attach(pivot, corners[1])
	local tail = Fx.attach(pivot, corners[1])
	local sweep = Fx.beam(head, tail, colors, 0.16, 0.75)
	sweep.Transparency = NumberSequence.new(0.96, 0.0)
	sweep.Segments = 1
	local runner = Cosmos.orb(
		pivot,
		"BoardChase",
		pivot.CFrame,
		if reduced then 0.26 else 0.56,
		color:Lerp(Fx.white, 0.65),
		0.03
	)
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
			11,
			NumberRange.new(0.69, 1.52),
			NumberRange.new(0.9, 3.2),
			NumberSequence.new(0.55, 0)
		)
		dust.SpreadAngle = Vector2.new(70, 70)
	end
	local seed = anchor.Position.X * 0.016
	Motion.watch(pivot, if reduced then 14 else 27, function(t)
		local phase = (t * (if reduced then 0.62 else 1.45) + seed) % 4
		local i = math.floor(phase) + 1
		local from, to = corners[i], corners[i % 4 + 1]
		local u = phase % 1
		head.Position = from:Lerp(to, math.max(0, u - 0.61))
		tail.Position = from:Lerp(to, u)
		runner.CFrame = anchor.CFrame * CFrame.new(tail.Position)
		Geometry.resize(ring, 3.6 + 0.18 * math.sin(t * 2), -t * 0.35, CFrame.identity)
	end)
	return pivot
end

return WorldSpectacle
