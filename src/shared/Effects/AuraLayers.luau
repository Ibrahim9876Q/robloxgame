--!strict
local Fx = require(script.Parent.Primitives)
local Textures = require(script.Parent.Textures)

local AuraLayers = {}
export type Layer = { emitter: ParticleEmitter, size: number }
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
	size: number
): ParticleEmitter
	local emitter = Fx.particles(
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
	Textures.bind(emitter, texture)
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
	mark: Textures.Key,
	intensity: number,
	detail: boolean
): { Layer }
	local core = AuraLayers.mote(
		rootVolume,
		"BodyPlasma",
		mark,
		color,
		math.round(17 * intensity),
		NumberRange.new(0.4, 1),
		NumberRange.new(2.5, 3.5),
		2.35
	)
	core.RotSpeed = NumberRange.new(-480, 480)
	core.Acceleration = Vector3.yAxis * 1.7
	local fog = AuraLayers.mote(
		torsoVolume,
		"BodyGlow",
		"glow",
		color,
		math.round(4 * intensity),
		NumberRange.new(1.5, 1.9),
		NumberRange.new(0.38, 1.1),
		4.7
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
			4.15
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
			1.3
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
	rate: number
): ParticleEmitter
	local arcs = AuraLayers.mote(
		parent,
		"ForkedDischarge",
		"lightningFlipbook",
		color,
		rate,
		NumberRange.new(0.05, 0.15),
		NumberRange.new(0),
		size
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
	rate: number
): ParticleEmitter
	local ripple = AuraLayers.mote(
		parent,
		"GroundRipples",
		"shockwave",
		color,
		rate,
		NumberRange.new(0.43, 0.74),
		NumberRange.new(1, 2),
		size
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

return AuraLayers
