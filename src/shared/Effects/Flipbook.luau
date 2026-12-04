--!strict
local Flipbook = {}

export type Mode = "Loop" | "OneShot" | "PingPong" | "Random"
export type Options = {
	name: string?,
	mode: (Mode | Enum.ParticleFlipbookMode)?,
	framerate: (number | NumberRange)?,
	color: (Color3 | ColorSequence)?,
	width: (number | NumberSequence)?,
	fallback: string?,
	lightEmission: number?,
	brightness: number?,
	rate: number?,
	enabled: boolean?,
	lifetime: NumberRange?,
	speed: NumberRange?,
	transparency: NumberSequence?,
	spreadAngle: Vector2?,
	rotation: NumberRange?,
	rotSpeed: NumberRange?,
	acceleration: Vector3?,
	lockedToPart: boolean?,
	startRandom: boolean?,
	blendFrames: boolean?,
	zOffset: number?,
}

local modes = {
	Loop = Enum.ParticleFlipbookMode.Loop,
	OneShot = Enum.ParticleFlipbookMode.OneShot,
	PingPong = Enum.ParticleFlipbookMode.PingPong,
	Random = Enum.ParticleFlipbookMode.Random,
}
local sparkles = "rbxasset://textures/particles/sparkles_main.dds"
local fade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.14, 0.16),
	NumberSequenceKeypoint.new(0.64, 0.28),
	NumberSequenceKeypoint.new(1, 1),
})

local function halfWidth(width: number | NumberSequence): NumberSequence
	if typeof(width) == "number" then
		return NumberSequence.new(width * 0.5)
	end
	local points: { NumberSequenceKeypoint } = {}
	for i, point in width.Keypoints do
		points[i] = NumberSequenceKeypoint.new(point.Time, point.Value * 0.5, point.Envelope * 0.5)
	end
	return NumberSequence.new(points)
end

function Flipbook.emitter(parent: Instance, sheetId: string?, opts: Options?): ParticleEmitter
	local options: Options = opts or {}
	local mode = options.mode or "Loop"
	local framerate = options.framerate or 24
	local tint = options.color or Color3.new(1, 1, 1)
	local hasSheet = sheetId ~= nil and sheetId ~= ""
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = options.name or "Flipbook"
	emitter.Texture = if hasSheet and sheetId then sheetId else options.fallback or sparkles
	emitter.FlipbookLayout = if hasSheet
		then Enum.ParticleFlipbookLayout.Grid4x4
		else Enum.ParticleFlipbookLayout.None
	emitter.FlipbookMode = if typeof(mode) == "string" then modes[mode] else mode
	emitter.FlipbookFramerate = if typeof(framerate) == "number"
		then NumberRange.new(framerate)
		else framerate
	emitter.FlipbookBlendFrames = options.blendFrames ~= false
	emitter.FlipbookStartRandom = options.startRandom == true
	emitter.Color = if typeof(tint) == "Color3" then ColorSequence.new(tint) else tint
	emitter.Size = halfWidth(options.width or 1)
	emitter.LightEmission = options.lightEmission or 0.85
	emitter.LightInfluence = 0
	emitter.Brightness = options.brightness or 1
	emitter.Lifetime = options.lifetime or NumberRange.new(0.7)
	emitter.Speed = options.speed or NumberRange.new(0)
	emitter.SpreadAngle = options.spreadAngle or Vector2.zero
	emitter.Transparency = options.transparency or fade
	emitter.Acceleration = options.acceleration or Vector3.zero
	emitter.Rotation = options.rotation or NumberRange.new(0)
	emitter.RotSpeed = options.rotSpeed or NumberRange.new(0)
	emitter.LockedToPart = options.lockedToPart == true
	emitter.ZOffset = options.zOffset or 0
	emitter.Rate = options.rate or 0
	emitter.Enabled = options.enabled ~= false and emitter.Rate > 0
	emitter.Parent = parent
	return emitter
end

return Flipbook
