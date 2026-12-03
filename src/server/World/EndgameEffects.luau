--!strict

local Build = require(script.Parent.Build)

local EndgameEffects = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FLICKER = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.21, 0.22),
	NumberSequenceKeypoint.new(0.66, 0.53),
	NumberSequenceKeypoint.new(1, 1),
})

export type MoteSettings = {
	name: string,
	color: Color3,
	size: Vector3,
	rate: number,
	speed: NumberRange,
	lifetime: NumberRange,
	radius: number,
	scale: number,
}

function EndgameEffects.point(parent: BasePart, frame: CFrame): Attachment
	local point = Instance.new("Attachment")
	point.CFrame = frame
	point.Parent = parent
	return point
end

function EndgameEffects.beam(
	parent: Instance,
	name: string,
	first: Attachment,
	last: Attachment,
	color: ColorSequence,
	width: number,
	endWidth: number,
	transparency: NumberSequence
): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = first
	beam.Attachment1 = last
	beam.Color = color
	beam.Width0 = width
	beam.Width1 = endWidth
	beam.Transparency = transparency
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 1
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Parent = parent
	return beam
end

function EndgameEffects.motes(parent: Instance, position: Vector3, settings: MoteSettings)
	local carrier =
		Build.anchor(parent, settings.name .. " Volume", settings.size, CFrame.new(position))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = settings.name
	emitter.Texture = SPARKLE
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Speed = settings.speed
	emitter.Lifetime = settings.lifetime
	emitter.Rate = settings.rate
	emitter.Color = ColorSequence.new(settings.color, settings.color:Lerp(Build.white, 0.48))
	emitter.Transparency = FLICKER
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, settings.scale * 0.58),
		NumberSequenceKeypoint.new(0.3, settings.scale),
		NumberSequenceKeypoint.new(1, settings.scale * 0.21),
	})
	emitter.Rotation = NumberRange.new(-180, 180)
	emitter.RotSpeed = NumberRange.new(-19, 19)
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.LightEmission = 0.84
	emitter.LightInfluence = 0
	emitter:SetAttribute("AmbientRadius", settings.radius)
	emitter.Enabled = false
	emitter.Parent = carrier
end

return EndgameEffects
