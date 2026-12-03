--!strict
local Workspace = game:GetService("Workspace")

local Types = require(script.Parent.Parent.Types)
local Air = require(script.Parent.AuraAir)
local Nebula = require(script.Parent.AuraNebula)
local Relics = require(script.Parent.AuraRelics)
local Fx = require(script.Parent.Primitives)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)
local Void = require(script.Parent.AuraVoid)

local Spectacle = {}

type Step = (number) -> ()
type Style = {
	radius: number,
	ink: Color3?,
	mark: Textures.Key,
	accent: Textures.Key,
	deepVortex: boolean?,
}

local groundStyles: { [string]: Style } = {
	emberheart = { radius = 7.6, mark = "vortex", accent = "shockwave" },
	frostveil = {
		radius = 6.7,
		ink = Color3.fromRGB(95, 186, 254),
		mark = "rune",
		accent = "shockwave",
	},
	stormborn = { radius = 9, mark = "rune", accent = "vortex" },
	duskweaver = { radius = 7.65, mark = "vortex", accent = "rune" },
	solaris = { radius = 9, mark = "rune", accent = "shockwave" },
	voidtouched = {
		radius = 10.5,
		ink = Color3.fromRGB(60, 211, 197),
		mark = "galaxy",
		accent = "vortex",
		deepVortex = true,
	},
	starforged = {
		radius = 11.5,
		ink = Color3.fromRGB(255, 117, 232),
		mark = "galaxy",
		accent = "vortex",
	},
	eclipse = {
		radius = 10.2,
		ink = Color3.fromRGB(255, 69, 100),
		mark = "rune",
		accent = "shockwave",
	},
	celestial_crown = {
		radius = 11.65,
		ink = Color3.fromRGB(255, 193, 71),
		mark = "rune",
		accent = "shockwave",
	},
	primordial = {
		radius = 13.5,
		ink = Color3.fromRGB(113, 225, 255),
		mark = "galaxy",
		accent = "rune",
	},
}

local pink = Color3.fromRGB(255, 105, 218)
local arc = math.pi * 2
local pulse = TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local function floorSeal(
	pivot: BasePart,
	style: Style,
	color: Color3,
	secondary: Color3,
	order: number,
	lite: boolean
)
	local canvas =
		Sigil.canvas(pivot, style.radius * (if lite then 1.44 else 2.24), CFrame.new(0, 0.19, 0))
	Sigil.image(canvas, "glow", color, 0.98, if lite then 0.83 else 0.46, 1)
	local mark = Sigil.image(canvas, style.mark, color, 0.87, if lite then 0.46 else 0.12, 2)
	if lite then
		return
	end
	if style.deepVortex then
		canvas.Brightness = 1.35
		local stream = Sigil.image(canvas, "vortex", Color3.fromRGB(52, 116, 239), 0.98, 0.32, 3)
		Sigil.image(canvas, "glow", Color3.fromRGB(57, 244, 249), 0.29, 0.28, 4)
		Sigil.spin(mark, -6.8)
		Sigil.spin(stream, -4.5)
		return
	end
	local edge =
		Sigil.image(canvas, style.accent, secondary, if order >= 10 then 0.97 else 0.9, 0.36, 3)
	if order >= 10 then
		local inner = Sigil.image(canvas, "shockwave", color:Lerp(Fx.white, 0.48), 0.58, 0.62, 4)
		Fx.tween(inner, pulse, { ImageTransparency = 0.29, Size = UDim2.fromScale(0.69, 0.69) })
	end
	Sigil.spin(mark, if order >= 10 then 7 else 11)
	Sigil.spin(edge, -12)
end

local function pillars(
	pivot: BasePart,
	color: ColorSequence,
	radius: number,
	height: number,
	count: number,
	steps: { Step },
	guardCamera: boolean?
)
	local anchors: { Attachment } = table.create(count)
	local tips: { Attachment } = table.create(count)
	local beams: { Beam } = table.create(count)
	for i = 1, count do
		local bottom = Fx.attach(pivot, Vector3.zero)
		local top = Fx.attach(pivot, Vector3.zero)
		anchors[i] = bottom
		tips[i] = top
		local body = Fx.beam(bottom, top, color, 2.3, 0.12)
		Textures.bind(body, "ray")
		body.TextureSpeed = 0
		body.Brightness = 1.05
		body.Transparency = NumberSequence.new(0.3, 1)
		beams[i] = body
	end
	table.insert(steps, function(t)
		local camera = Workspace.CurrentCamera
		local view = if guardCamera and camera
			then pivot.CFrame:PointToObjectSpace(camera.CFrame.Position)
			else nil
		for i, foot in anchors do
			local a = i * arc / count + t * 0.59
			local near = Vector3.new(math.cos(a) * radius, 0.22, math.sin(a) * radius)
			foot.Position = near
			local top = near * 0.80 + Vector3.new(0, height + 2.8 * math.sin(t * 2.9 + i), 0)
			tips[i].Position = top
			if view then
				local axis = top - near
				local progress = math.clamp((view - near):Dot(axis) / axis:Dot(axis), 0, 1)
				local delta = view - (near + axis * progress)
				local beam = beams[i]
				beam.Enabled = delta:Dot(delta) > (if beam.Enabled then 5.76 else 7.84)
			end
		end
	end)
end

local function shootingStars(pivot: BasePart, color: ColorSequence, steps: { Step }, scale: number)
	local first = Fx.attach(pivot, Vector3.zero)
	local endPoint = Fx.attach(pivot, Vector3.zero)
	local beam = Fx.beam(first, endPoint, color, 0.56, 0.04)
	Textures.bind(beam, "ray")
	beam.TextureSpeed = 0
	beam.Transparency = NumberSequence.new(0.04, 1)
	local halo = Fx.particles(
		first,
		Fx.spark,
		color,
		0,
		NumberRange.new(0.12, 0.2),
		NumberRange.new(0),
		NumberSequence.new(1.15 * scale, 0.05)
	)
	Textures.bind(halo, "star")
	halo.LockedToPart = true
	local last = -1
	table.insert(steps, function(t)
		local stride = t / 3.35 + 0.02
		local frame = math.floor(stride)
		local p = (stride - frame) / 0.24
		local visible = p < 1
		beam.Enabled = visible
		if visible then
			local side = if frame % 2 == 0 then 1 else -1
			local begin = Vector3.new(-11 * side, 13, -4.1)
			local finish = Vector3.new(10 * side, 3.4, 4.6)
			local position = begin:Lerp(finish, p) * scale
			first.Position = position
			endPoint.Position = position:Lerp(begin * scale, 0.54)
			if frame ~= last then
				last = frame
				halo:Emit(2)
			end
		end
	end)
end

local function duskTendrils(pivot: BasePart, steps: { Step })
	local tint = ColorSequence.new(Color3.fromRGB(65, 38, 151), Color3.fromRGB(159, 58, 217))
	local highlights =
		ColorSequence.new(Color3.fromRGB(249, 135, 233), Color3.fromRGB(126, 70, 234))
	for i = 1, 4 do
		local side = if i % 2 == 0 then 1 else -1
		local upper = i > 2
		local y = if upper then 4.7 else 2.25
		local from = Fx.attach(pivot, Vector3.new(side * 0.78, y, 0.78))
		from.CFrame = CFrame.fromMatrix(
			from.Position,
			Vector3.new(side * 0.83, if upper then -0.29 else 0.39, 0.49).Unit,
			Vector3.yAxis
		)
		local tip = Fx.attach(pivot, Vector3.zero)
		local body = Fx.beam(from, tip, tint, if upper then 1.64 else 1.27, 0.065)
		body.Name = "Dusk Smoke Tendril"
		body.LightEmission = 0.22
		body.Brightness = 1.12
		body.Segments = 16
		body.CurveSize0, body.CurveSize1 = 3.3, 2.7
		body.Transparency = NumberSequence.new(0.37, 0.87)
		Textures.bind(body, "wisp")
		body.TextureSpeed = -0.65
		local thread = Fx.beam(from, tip, highlights, 0.135, 0.019)
		thread.CurveSize0, thread.CurveSize1 = 3.8, 2.16
		thread.Segments = 14
		thread.LightEmission = 0.54
		thread.Transparency = NumberSequence.new(0.39, 0.91)
		local cloud, plume = Air.layer(pivot, "wisp", tint, 7, 2.72, 1.22, 1.32, 0.38, Vector3.zero)
		plume.RotSpeed = NumberRange.new(-24, 28)
		plume.LightEmission = 0.22
		local dust, stars =
			Air.layer(pivot, "star", highlights, 7, 0.36, 1.35, 1.28, 0.24, Vector3.zero)
		table.insert(steps, function(t)
			local beat = t * 1.47 + i * 1.7
			local edge = Vector3.new(
				side * (if upper then 5.22 else 4.42),
				y + (if upper then 1.02 else -0.21) + math.sin(beat) * 0.9,
				2.45 + 0.52 * math.cos(beat)
			)
			tip.CFrame = CFrame.fromMatrix(
				edge,
				Vector3.new(side * 0.52, if upper then 0.74 else -0.69, -0.23).Unit,
				Vector3.yAxis
			)
			cloud.Position = from.Position:Lerp(edge, 0.56)
				+ Vector3.new(0, -0.40 + 0.19 * math.sin(beat), 0.77)
			dust.Position = from.Position:Lerp(edge, 0.52 + 0.28 * math.sin(beat * 0.82))
		end)
		Air.clearNearCamera(plume, cloud, steps, 4.25)
		Air.clearNearCamera(stars, dust, steps, 2.7)
	end
end

function Spectacle.build(pivot: BasePart, title: Types.TitleDef, steps: { Step }, lite: boolean)
	local style = groundStyles[title.id]
	if not style then
		return
	end
	local order = title.order
	local color = style.ink or title.primary
	local accent = if title.id == "eclipse"
		then Color3.fromRGB(255, 125, 52)
		elseif title.id == "celestial_crown" then Color3.fromRGB(255, 222, 110)
		elseif title.id == "duskweaver" then Color3.fromRGB(192, 85, 178)
		else title.secondary
	local tint = ColorSequence.new(color, accent)
	floorSeal(pivot, style, color, accent, order, lite)
	if lite then
		return
	end

	local key = title.id
	if key == "emberheart" then
		for i = 1, 2 do
			local flame, emitter = Air.layer(
				pivot,
				"flame",
				ColorSequence.new(Fx.white, color),
				15,
				5.65,
				1.07,
				2.9,
				0.23,
				Vector3.zero
			)
			emitter.Rotation = NumberRange.new(-12, 12)
			emitter.RotSpeed = NumberRange.new(-22, 22)
			Air.orbit(flame, steps, 4.05, 0.8, 2.4, i * math.pi)
		end
		local ash = Air.layer(pivot, "star", tint, 18, 0.7, 1.85, 4.9, 0.19, Vector3.zero)
		Air.orbit(ash, steps, 4.75, 1.0, -1.8, 1.4)
	elseif key == "frostveil" then
		for i = 1, 2 do
			local snow, flakes =
				Air.layer(pivot, "star", tint, 19, 0.59, 2.26, 2.85, 0.25, Vector3.zero)
			flakes.EmissionDirection = Enum.NormalId.Bottom
			flakes.Acceleration = Vector3.new(0.46, -0.69, 0)
			Air.orbit(snow, steps, 4.65, 6.75, 1.08, i * math.pi)
			Air.clearNearCamera(flakes, snow, steps, 3.6)
		end
		local mist, vapor = Air.layer(
			pivot,
			"wisp",
			ColorSequence.new(color, Color3.fromRGB(87, 166, 233)),
			11,
			3.1,
			1.65,
			1.28,
			0.51,
			Vector3.zero
		)
		table.insert(steps, function(t)
			local a = -2.1 * t
			mist.Position =
				Vector3.new(3.7 * math.cos(a), 0.51 + 0.15 * math.sin(a * 2), 3.7 * math.sin(a))
		end)
		Air.clearNearCamera(vapor, mist, steps, 4.3)
	elseif key == "stormborn" then
		local sparks = Air.layer(
			pivot,
			"lightning",
			ColorSequence.new(Fx.white, color),
			16,
			6.3,
			0.37,
			1,
			0.18,
			Vector3.zero
		)
		Air.orbit(sparks, steps, 5.9, 3.1, -4.3, 1.85)
		pillars(pivot, tint, 6.55, 9.1, 4, steps)
	elseif key == "duskweaver" then
		duskTendrils(pivot, steps)
	elseif key == "solaris" then
		pillars(pivot, ColorSequence.new(Fx.white, color), 6.9, 13.3, 6, steps, true)
		local corona, glow = Air.layer(pivot, "glow", tint, 8, 2.9, 1.0, 1.75, 0.57, Vector3.zero)
		Air.orbit(corona, steps, 5.25, 2, 1.45, 0)
		Air.clearNearCamera(glow, corona, steps, 4.6)
		Relics.orbit(pivot, accent, 6.7, 7, steps, false)
	elseif key == "voidtouched" then
		Void.build(pivot, steps)
	elseif key == "starforged" then
		Nebula.build(pivot, steps)
		shootingStars(pivot, ColorSequence.new(Fx.white, pink), steps, 0.85)
		Relics.orbit(pivot, pink, 6.2, 5, steps, true)
	elseif key == "primordial" then
		for i = 1, 3 do
			local cloud, emitter = Air.layer(
				pivot,
				if i == 3 then "nebula" else "wisp",
				Fx.rainbow,
				9,
				3.5,
				1.32,
				1.45,
				0.58,
				Vector3.zero
			)
			Air.orbit(cloud, steps, 5.4, 1.8 + i * 1.5, 1.28 + i * 0.14, i * arc / 3)
			Air.clearNearCamera(emitter, cloud, steps, 5.25)
		end
		local stars, sparks =
			Air.layer(pivot, "star", Fx.rainbow, 23, 0.68, 1.7, 2.8, 0.13, Vector3.zero)
		Air.orbit(stars, steps, 5.1, 3.7, -1.38, 0)
		Air.clearNearCamera(sparks, stars, steps, 5.2)
		shootingStars(pivot, Fx.rainbow, steps, 1.3)
		pillars(pivot, Fx.rainbow, 7.8, 18.5, 7, steps, true)
		Relics.orbit(pivot, color, 8.3, 8, steps, false)
	elseif key == "eclipse" then
		local inferno, embers =
			Air.layer(pivot, "wisp", tint, 12, 3.35, 1.05, 1.6, 0.42, Vector3.zero)
		Air.orbit(inferno, steps, 5.15, 3.6, 1.45, 0)
		Air.clearNearCamera(embers, inferno, steps, 5)
		pillars(pivot, tint, 6.7, 10.5, 4, steps, true)
		Relics.orbit(pivot, color, 6.1, 6, steps, false)
	end
end

return Spectacle
