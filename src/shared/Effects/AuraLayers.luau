--!strict
local Assets = require(script.Parent.Parent.Config.Assets)
local Flipbook = require(script.Parent.Flipbook)
local Fx = require(script.Parent.Primitives)
local Textures = require(script.Parent.Textures)

local AuraLayers = {}
export type Layer = { emitter: ParticleEmitter, size: number }
export type Sheet = { id: string?, fallback: string, mode: Flipbook.Mode?, blendFrames: boolean? }
export type BodyStyle = {
	plasma: Sheet,
	haze: Sheet,
	spin: NumberRange,
	drift: NumberRange,
	brightness: number,
}
local fade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.13, 0.17),
	NumberSequenceKeypoint.new(0.55, 0.47),
	NumberSequenceKeypoint.new(1, 1),
})
local softFade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.68),
	NumberSequenceKeypoint.new(0.7, 0.82),
	NumberSequenceKeypoint.new(1, 1),
})
local streakSquash = NumberSequence.new({
	NumberSequenceKeypoint.new(0, -0.3),
	NumberSequenceKeypoint.new(0.2, -0.75),
	NumberSequenceKeypoint.new(1, -0.5),
})

function AuraLayers.mote(
	parent: Instance,
	name: string,
	texture: Textures.Key,
	tint: ColorSequence,
	rate: number,
	life: NumberRange,
	speed: NumberRange,
	size: number,
	sheet: Sheet?
): ParticleEmitter
	local emitter = if sheet
		then Flipbook.emitter(parent, sheet.id, {
			name = name,
			mode = sheet.mode,
			blendFrames = sheet.blendFrames,
			fallback = sheet.fallback,
			color = tint,
			rate = rate,
			lifetime = life,
			speed = speed,
			width = NumberSequence.new(size * 2, size * 0.6),
			brightness = 1.5,
			startRandom = sheet.mode ~= "OneShot",
		})
		else Fx.particles(
			parent,
			Fx.spark,
			tint,
			rate,
			life,
			speed,
			NumberSequence.new(size, size * 0.3)
		)
	emitter.Name = name
	emitter.Transparency = fade
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Shape = Enum.ParticleEmitterShape.Sphere
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	emitter.SpreadAngle = Vector2.new(90, 90)
	emitter.Rotation = NumberRange.new(-360, 360)
	emitter.RotSpeed = NumberRange.new(-95, 95)
	if not sheet then
		Textures.bind(emitter, texture)
	end
	return emitter
end

function AuraLayers.volume(parent: Instance, root: BasePart, name: string, size: Vector3): Part
	local volume = Fx.part(name, size, root.CFrame, Fx.white, 1)
	Fx.weld(volume, root)
	volume.Parent = parent
	return volume
end

function AuraLayers.body(
	rootVolume: BasePart,
	torsoVolume: BasePart,
	color: ColorSequence,
	mark: Textures.Key | BodyStyle,
	intensity: number,
	detail: boolean
): { Layer }
	local style = if typeof(mark) == "table" then mark else nil
	local core = AuraLayers.mote(
		rootVolume,
		"BodyPlasma",
		if typeof(mark) == "string" then mark else "wisp",
		color,
		math.round(17 * intensity),
		NumberRange.new(0.4, 1),
		if style then style.drift else NumberRange.new(2.5, 3.5),
		2.35,
		if style then style.plasma else nil
	)
	core.RotSpeed = if style then style.spin else NumberRange.new(-480, 480)
	if style then
		core.Brightness = style.brightness
		core.Rotation = NumberRange.new(-26, 26)
		core.SpreadAngle = Vector2.new(26, 26)
	end
	core.Acceleration = Vector3.yAxis * 1.7
	local fog = AuraLayers.mote(
		torsoVolume,
		"BodyGlow",
		"glow",
		color,
		math.round(4 * intensity),
		NumberRange.new(1.5, 1.9),
		NumberRange.new(0.38, 1.1),
		4.7,
		if style then style.haze else nil
	)
	fog.Transparency = softFade
	fog.Brightness = 1.3
	fog.LightEmission = 0.84
	local layers: { Layer } = {
		{ emitter = core, size = 2.35 },
		{ emitter = fog, size = 4.7 },
	}
	if detail then
		local smoke = AuraLayers.mote(
			rootVolume,
			"IonMist",
			"wisp",
			color,
			3,
			NumberRange.new(1.55, 2.2),
			NumberRange.new(1.1, 2.4),
			4.15,
			if style then { id = Assets.Flipbooks.wisp.glow, fallback = Fx.smoke } else nil
		)
		smoke.Transparency = softFade
		smoke.Brightness = 0.68
		smoke.Acceleration = Vector3.yAxis * 0.65
		table.insert(layers, { emitter = smoke, size = 4.15 })
		local streaks = AuraLayers.mote(
			torsoVolume,
			"IonStreaks",
			"star",
			color,
			5,
			NumberRange.new(0.37, 0.73),
			NumberRange.new(3.1, 5.2),
			1.3,
			if style then { id = Assets.Flipbooks.star.core, fallback = Fx.spark } else nil
		)
		streaks.Squash = streakSquash
		streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
		streaks.Rotation = NumberRange.new(0)
		streaks.RotSpeed = NumberRange.new(0)
		table.insert(layers, { emitter = streaks, size = 1.3 })
	end
	return layers
end

function AuraLayers.lightning(
	parent: BasePart,
	color: ColorSequence,
	size: number,
	rate: number,
	useFlipbook: boolean?
): ParticleEmitter
	local arcs = AuraLayers.mote(
		parent,
		"ForkedDischarge",
		"lightningFlipbook",
		color,
		rate,
		if useFlipbook then NumberRange.new(0.23, 0.38) else NumberRange.new(0.05, 0.15),
		NumberRange.new(0),
		size,
		if useFlipbook
			then { id = Assets.Flipbooks.crackle.rim, fallback = Fx.spark, blendFrames = false }
			else nil
	)
	arcs.Brightness = 2.4
	arcs.LightEmission = 1
	arcs.RotSpeed = NumberRange.new(0)
	arcs.LockedToPart = true
	return arcs
end

function AuraLayers.floor(
	parent: BasePart,
	color: ColorSequence,
	size: number,
	rate: number,
	useFlipbook: boolean?
): ParticleEmitter
	local ripple = AuraLayers.mote(
		parent,
		"GroundRipples",
		"shockwave",
		color,
		rate,
		NumberRange.new(0.43, 0.74),
		NumberRange.new(1, 2),
		size,
		if useFlipbook
			then {
				id = Assets.Flipbooks.shockwave.body,
				fallback = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
				mode = "OneShot",
			}
			else nil
	)
	ripple.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ripple.SpreadAngle = Vector2.zero
	ripple.LightEmission = 1
	ripple.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.32, 0.75),
		NumberSequenceKeypoint.new(0.77, 0.92),
		NumberSequenceKeypoint.new(1, 1),
	})
	return ripple
end

function AuraLayers.solarFlare(
	pivot: BasePart,
	primary: Color3,
	secondary: Color3
): ((number, number) -> ())?
	local sheet = Assets.Flipbooks.wisp
	local specs = {
		{ id = sheet.glow, tint = primary, depth = 0, brightness = 0.95 },
		{ id = sheet.rim, tint = primary:Lerp(secondary, 0.18), depth = 0.01, brightness = 1.15 },
		{ id = sheet.body, tint = secondary, depth = 0.02, brightness = 1.25 },
		{ id = sheet.core, tint = secondary:Lerp(Fx.white, 0.81), depth = 0.03, brightness = 1.4 },
	}
	local anchor: Attachment?
	local emitters: { ParticleEmitter } = {}
	local life = NumberRange.new(0.84)
	local speed = NumberRange.new(0.95)
	for _, spec in specs do
		if spec.id and spec.id ~= "" then
			local parent = anchor or Fx.attach(pivot, Vector3.zero)
			anchor = parent
			table.insert(
				emitters,
				Flipbook.emitter(parent, spec.id, {
					name = "SolarFlare",
					color = spec.tint,
					width = 5.6,
					lifetime = life,
					speed = speed,
					brightness = spec.brightness,
					zOffset = spec.depth,
				})
			)
		end
	end
	local point = anchor
	if not point then
		return nil
	end
	local nextFlare, previousScale = 0, -1
	return function(now, scale)
		if now < nextFlare then
			return
		end
		nextFlare = now + 0.64
		local angle = now * 1.7
		point.Position = Vector3.new(math.cos(angle) * 2.6, 2.3, math.sin(angle) * 2.6) * scale
		if math.abs(scale - previousScale) > 0.025 then
			previousScale = scale
			local size = NumberSequence.new(2.2 * scale, 3.1 * scale)
			for _, emitter in emitters do
				emitter.Size = size
			end
		end
		-- Fixed speed, rotation and lifetime keep every layer of this flare in phase.
		for _, emitter in emitters do
			emitter:Emit(1)
		end
	end
end

return AuraLayers
