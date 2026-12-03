--!strict
local Types = require(script.Parent.Parent.Types)
local Relics = require(script.Parent.AuraRelics)
local Fx = require(script.Parent.Primitives)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local Spectacle = {}

type Step = (number) -> ()
type Style = {
	radius: number,
	ink: Color3?,
	mark: Textures.Key,
	accent: Textures.Key,
}

local groundStyles: { [string]: Style } = {
	emberheart = { radius = 7.6, mark = "vortex", accent = "shockwave" },
	frostveil = { radius = 8.1, mark = "rune", accent = "shockwave" },
	stormborn = { radius = 9, mark = "rune", accent = "vortex" },
	duskweaver = { radius = 9.6, mark = "vortex", accent = "rune" },
	solaris = { radius = 9, mark = "rune", accent = "shockwave" },
	voidtouched = {
		radius = 11,
		ink = Color3.fromRGB(73, 247, 222),
		mark = "vortex",
		accent = "shockwave",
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
		radius = 11,
		ink = Color3.fromRGB(255, 217, 131),
		mark = "rune",
		accent = "vortex",
	},
	primordial = {
		radius = 13.5,
		ink = Color3.fromRGB(113, 225, 255),
		mark = "galaxy",
		accent = "rune",
	},
}

local violet = Color3.fromRGB(139, 65, 255)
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
	local edge =
		Sigil.image(canvas, style.accent, secondary, if order >= 10 then 0.97 else 0.9, 0.36, 3)
	if order >= 10 then
		local inner = Sigil.image(canvas, "shockwave", color:Lerp(Fx.white, 0.48), 0.58, 0.62, 4)
		Fx.tween(inner, pulse, { ImageTransparency = 0.29, Size = UDim2.fromScale(0.69, 0.69) })
	end
	Sigil.spin(mark, if order >= 10 then 7 else 11)
	Sigil.spin(edge, -12)
end

local function airLayer(
	pivot: BasePart,
	key: Textures.Key,
	color: ColorSequence,
	rate: number,
	diameter: number,
	life: number,
	speed: number,
	alpha: number,
	offset: Vector3
): (Attachment, ParticleEmitter)
	local anchor = Fx.attach(pivot, offset)
	local emitter = Fx.particles(
		anchor,
		Fx.smoke,
		color,
		rate,
		NumberRange.new(life * 0.7, life),
		NumberRange.new(speed * 0.6, speed),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, diameter * 0.28),
			NumberSequenceKeypoint.new(0.4, diameter),
			NumberSequenceKeypoint.new(1, diameter * 1.18),
		})
	)
	Textures.bind(emitter, key)
	local cloud = key == "wisp" or key == "nebula" or key == "glow"
	emitter.LightEmission = if cloud then 0.32 else 0.86
	emitter.Brightness = if cloud then 0.83 else 0.98
	emitter.SpreadAngle = Vector2.new(54, 54)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.24, alpha),
		NumberSequenceKeypoint.new(0.57, alpha + (1 - alpha) * 0.24),
		NumberSequenceKeypoint.new(1, 1),
	})
	return anchor, emitter
end

local function orbit(
	anchor: Attachment,
	steps: { Step },
	radius: number,
	height: number,
	rate: number,
	phase: number
)
	table.insert(steps, function(t)
		local a = t * rate + phase
		anchor.Position = Vector3.new(
			math.cos(a) * radius,
			height + math.sin(a * 1.7) * 1.4,
			math.sin(a) * radius
		)
	end)
end

local function pillars(
	pivot: BasePart,
	color: ColorSequence,
	radius: number,
	height: number,
	count: number,
	steps: { Step }
)
	local anchors: { Attachment } = table.create(count)
	local tips: { Attachment } = table.create(count)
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
	end
	table.insert(steps, function(t)
		for i, foot in anchors do
			local a = i * arc / count + t * 0.59
			local near = Vector3.new(math.cos(a) * radius, 0.22, math.sin(a) * radius)
			foot.Position = near
			tips[i].Position = near * 0.80 + Vector3.new(0, height + 2.8 * math.sin(t * 2.9 + i), 0)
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
		local stride = t / 2.45 + 0.02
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

function Spectacle.build(pivot: BasePart, title: Types.TitleDef, steps: { Step }, lite: boolean)
	local style = groundStyles[title.id]
	if not style then
		return
	end
	local order = title.order
	local color = style.ink or title.primary
	local accent = if title.id == "eclipse" then Color3.fromRGB(255, 125, 52) else title.secondary
	local tint = ColorSequence.new(color, accent)
	floorSeal(pivot, style, color, accent, order, lite)
	if lite then
		return
	end

	local key = title.id
	if key == "emberheart" then
		for i = 1, 2 do
			local flame, emitter = airLayer(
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
			orbit(flame, steps, 4.05, 0.8, 2.4, i * math.pi)
		end
		local ash = airLayer(pivot, "star", tint, 18, 0.7, 1.85, 4.9, 0.19, Vector3.zero)
		orbit(ash, steps, 4.75, 1.0, -1.8, 1.4)
	elseif key == "frostveil" then
		for i = 1, 2 do
			local snow, flakes =
				airLayer(pivot, "star", tint, 17, 0.65, 2.55, 3.4, 0.3, Vector3.zero)
			flakes.EmissionDirection = Enum.NormalId.Bottom
			orbit(snow, steps, 5.5, 7.5, 1.08, i * math.pi)
		end
		local mist = airLayer(
			pivot,
			"wisp",
			ColorSequence.new(color, Color3.fromRGB(87, 166, 233)),
			11,
			6.2,
			2.15,
			1.9,
			0.65,
			Vector3.zero
		)
		orbit(mist, steps, 4.75, 0.25, -2.1, 0)
		Relics.orbit(pivot, accent, 5.9, 8, steps, false)
	elseif key == "stormborn" then
		local sparks = airLayer(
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
		orbit(sparks, steps, 5.9, 3.1, -4.3, 1.85)
		pillars(pivot, tint, 6.55, 9.1, 4, steps)
	elseif key == "duskweaver" then
		for i = 1, 3 do
			local smoke = airLayer(pivot, "wisp", tint, 10, 6.9, 2.4, 1.65, 0.65, Vector3.zero)
			orbit(smoke, steps, 5.25, 1.6 + i, -1.65, i * arc / 3)
		end
		local eyes = airLayer(
			pivot,
			"star",
			ColorSequence.new(accent, color),
			18,
			0.6,
			2,
			3.5,
			0.26,
			Vector3.zero
		)
		orbit(eyes, steps, 5.7, 2.6, 1.8, 0)
		Relics.orbit(pivot, accent, 6.4, 6, steps, true)
	elseif key == "solaris" then
		pillars(pivot, ColorSequence.new(Fx.white, color), 6.9, 13.3, 6, steps)
		local corona = airLayer(pivot, "glow", tint, 10, 4.15, 1.55, 3.45, 0.69, Vector3.zero)
		orbit(corona, steps, 5.25, 2, 1.45, 0)
		Relics.orbit(pivot, accent, 6.7, 7, steps, false)
	elseif key == "voidtouched" then
		Relics.umbra(pivot, color, steps)
		local current = airLayer(
			pivot,
			"nebula",
			ColorSequence.new(color, Color3.fromRGB(33, 53, 110)),
			20,
			7.5,
			1.9,
			2.2,
			0.46,
			Vector3.zero
		)
		orbit(current, steps, 5.8, 0.45, -2.7, math.pi)
		Relics.orbit(pivot, color, 6.6, 5, steps, true)
	elseif key == "starforged" or key == "primordial" then
		local prime = key == "primordial"
		for i = 1, 3 do
			local gradient = if prime
				then Fx.rainbow
				else ColorSequence.new(if i % 2 == 0 then violet else pink, violet)
			local cloud = airLayer(
				pivot,
				if i == 3 then "nebula" else "wisp",
				gradient,
				if prime then 9 else 10,
				if prime then 9.2 else 7.0,
				2.4,
				2.6,
				if i == 3 then 0.64 else 0.67,
				Vector3.zero
			)
			orbit(
				cloud,
				steps,
				if prime then 5.1 else 4.2,
				1.8 + i * 0.85,
				1.28 + i * 0.14,
				i * arc / 3
			)
		end
		local stars = airLayer(
			pivot,
			"star",
			if prime then Fx.rainbow else ColorSequence.new(Fx.white, pink),
			23,
			0.75,
			2.65,
			4.7,
			0.13,
			Vector3.zero
		)
		orbit(stars, steps, 5.1, 3.7, -1.38, 0)
		shootingStars(
			pivot,
			if prime then Fx.rainbow else ColorSequence.new(Fx.white, pink),
			steps,
			if prime then 1.3 else 1
		)
		if prime then
			pillars(pivot, Fx.rainbow, 7.8, 18.5, 7, steps)
			Relics.orbit(pivot, color, 8.3, 8, steps, false)
		else
			Relics.orbit(pivot, pink, 6.2, 5, steps, true)
		end
	elseif key == "eclipse" then
		local inferno = airLayer(pivot, "wisp", tint, 18, 8.2, 2.1, 2.1, 0.47, Vector3.zero)
		orbit(inferno, steps, 4.7, 3.6, 1.45, 0)
		pillars(pivot, tint, 6.7, 10.5, 4, steps)
		Relics.orbit(pivot, color, 6.1, 6, steps, false)
	elseif key == "celestial_crown" then
		local glitter = airLayer(pivot, "star", Fx.rainbow, 26, 1.15, 2.7, 5.5, 0.13, Vector3.zero)
		orbit(glitter, steps, 5.7, 4.8, -1.35, 0)
		pillars(pivot, Fx.rainbow, 6.2, 14.2, 5, steps)
		Relics.orbit(pivot, Color3.fromRGB(180, 231, 255), 6.7, 7, steps, false)
		shootingStars(pivot, Fx.rainbow, steps, 0.9)
	end
end

return Spectacle
