--!strict
local Types = require(script.Parent.Parent.Types)
local AuraLayers = require(script.Parent.AuraLayers)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local RarestAura = {}

type Style = {
	body: Textures.Key,
	seal: Textures.Key,
	radius: number,
	height: number,
	count: number,
	tilt: number,
	speed: number,
	core: string?,
	rainbow: boolean?,
}
local styles: { [string]: Style } = {
	solaris = {
		body = "flameFlipbook",
		seal = "rune",
		radius = 6.9,
		height = 5,
		count = 3,
		tilt = 0.9,
		speed = 0.9,
		core = "star",
	},
	voidtouched = {
		body = "nebula",
		seal = "vortex",
		radius = 7.5,
		height = 1.25,
		count = 3,
		tilt = 0.28,
		speed = -1.6,
		core = "void",
	},
	starforged = {
		body = "nebula",
		seal = "galaxy",
		radius = 7.4,
		height = 3.2,
		count = 3,
		tilt = 0.71,
		speed = 0.85,
	},
	eclipse = {
		body = "flameFlipbook",
		seal = "rune",
		radius = 7.4,
		height = 4.9,
		count = 2,
		tilt = 1.45,
		speed = -0.56,
		core = "eclipse",
	},
	celestial_crown = {
		body = "star",
		seal = "rune",
		radius = 8.2,
		height = 5.45,
		count = 4,
		tilt = 0.72,
		speed = 0.58,
		rainbow = true,
	},
	primordial = {
		body = "nebula",
		seal = "galaxy",
		radius = 10.4,
		height = 2.15,
		count = 5,
		tilt = 0.96,
		speed = 1.45,
		rainbow = true,
	},
}

function RarestAura.build(
	pivot: BasePart,
	root: BasePart,
	chest: BasePart,
	title: Types.TitleDef,
	steps: { (number) -> () },
	simple: boolean
)
	local style = styles[title.id]
	local main = if title.id == "voidtouched" then title.secondary else title.primary
	local edge = if title.id == "eclipse" then Color3.fromRGB(255, 137, 68) else title.secondary
	local palette = if style.rainbow
		then Fx.rainbow
		else ColorSequence.new(main:Lerp(Fx.white, 0.5), edge)
	local canvas = Sigil.canvas(pivot, style.radius * 2.3, CFrame.new(0, 0.22, 0))
	local seal = Sigil.image(canvas, style.seal, main, 0.95, if simple then 0.52 else 0.22, 2)
	local haze = Sigil.image(canvas, "glow", edge, 0.95, 0.64, 1)
	if simple then
		AuraLayers.floor(pivot, palette, style.radius, 3)
		return
	end

	local body = AuraLayers.volume(pivot, root, "TitlePlasma", Vector3.new(3.2, 2.1, 2.8))
	local mantle = AuraLayers.volume(pivot, chest, "TitleMantle", Vector3.new(2.6, 2.3, 2.3))
	AuraLayers.body(body, mantle, palette, style.body, 1.08, true)
	AuraLayers.lightning(body, palette, 6.15, 12)
	AuraLayers.lightning(mantle, palette, 3.75, 10)
	AuraLayers.floor(pivot, palette, style.radius * 1.4, 7)
	local ground = Geometry.circle(pivot, palette, 4, 0.87, 0.19, 0.74)

	local core: Part?
	local rim: Part?
	local corona: Geometry.Circle?
	if style.core then
		local dark = style.core ~= "star"
		local nucleus = Cosmos.orb(
			pivot,
			"TitleCore",
			pivot.CFrame,
			2.1,
			if dark then Color3.fromRGB(10, 5, 17) else main,
			0.05
		)
		if dark then
			nucleus.Material = Enum.Material.SmoothPlastic
			if style.core == "eclipse" then
				corona = Geometry.circle(pivot, palette, 4, 1, 0.55, 0.85)
			end
		else
			rim = Cosmos.orb(pivot, "TitleCorona", pivot.CFrame, 2.42, main, 0.62)
		end
		core = nucleus
	end
	local arcs: { Geometry.Circle } = {}
	for i = 1, style.count do
		local arc = Geometry.circle(
			pivot,
			palette,
			2,
			0.69,
			if style.core == "eclipse" then 0.52 else 0.36,
			0.85
		)
		for _, beam in arc.beams do
			Textures.bind(beam, "ray")
			beam.TextureSpeed = if i % 2 == 0 then -0.55 else 0.61
		end
		arcs[i] = arc
	end
	local axis: { Beam } = {}
	if title.id == "primordial" or title.id == "celestial_crown" then
		for _ = 1, 3 do
			local flare = Fx.beam(
				Fx.attach(pivot, Vector3.zero),
				Fx.attach(pivot, Vector3.zero),
				palette,
				2.35,
				0.06
			)
			Textures.bind(flare, "ray")
			flare.Transparency = NumberSequence.new(0.22, 1)
			flare.TextureSpeed = 0.9
			flare.CurveSize0 = 2.4
			table.insert(axis, flare)
		end
	end

	table.insert(steps, function(t)
		seal.Rotation = t * 17 * math.sign(style.speed) % 360
		haze.ImageTransparency = 0.6 + 0.13 * math.sin(t * 2.5)
		Geometry.resize(ground, style.radius * 0.79, -t * 0.47, CFrame.new(0, 0.23, 0))
		local coreY = style.height + 0.34 * math.sin(t * 2.45)
		local coreZ = if style.core == "eclipse"
			then -2.6
			else if style.core == "star" then -1.9 else 0
		local coreFrame = CFrame.new(0, coreY, coreZ)
		if core then
			local diameter = if style.core == "eclipse"
				then 3.8
				else if style.core == "star" then 1.95 else 1.75
			core.CFrame = pivot.CFrame * coreFrame
			core.Size = Vector3.one * diameter
			if rim then
				rim.CFrame = core.CFrame
				rim.Size = Vector3.one * diameter * (1.18 + 0.035 * math.sin(t * 6))
			end
		end
		if corona then
			Geometry.resize(
				corona,
				1.98 + 0.05 * math.sin(t * 5),
				t * 0.8,
				coreFrame * CFrame.Angles(math.pi * 0.5, 0, 0)
			)
		end
		for i, arc in arcs do
			local angle = t * style.speed + i * 1.71
			local upright = style.core == "eclipse"
			local twist = if upright then style.tilt else style.tilt * math.sin(angle * 0.52)
			local y = if style.core then coreY else style.height + (i - 1) * 0.72
			local plane = CFrame.new(0, y, coreZ)
				* CFrame.Angles(
					twist,
					0,
					if upright then 0 else style.tilt * math.cos(angle * 0.51)
				)
			local radius = if upright then 2.85 + i * 0.32 else style.radius * (0.42 + i * 0.08)
			Geometry.resize(arc, radius, if i % 2 == 0 then angle else -angle, plane)
		end
		for i, beam in axis do
			local angle = t * 1.33 + i * math.pi * 2 / #axis
			local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local from, to = beam.Attachment0, beam.Attachment1
			if from and to then
				from.Position = side * (style.radius * 0.42) + Vector3.yAxis * 0.25
				to.Position = side * (style.radius * 0.73)
					+ Vector3.yAxis * (8 + 3 * math.sin(angle + t))
			end
		end
	end)
end

return RarestAura
