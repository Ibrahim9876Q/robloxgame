--!strict
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Parent.Config)
local Types = require(script.Parent.Parent.Types)

local Fx = {}

Fx.spark = "rbxasset://textures/particles/sparkles_main.dds"
Fx.fire = "rbxasset://textures/particles/fire_main.dds"
Fx.smoke = "rbxasset://textures/particles/smoke_main.dds"
Fx.soft = "rbxasset://textures/particles/explosion01_core_main.dds"
Fx.white = Color3.new(1, 1, 1)
Fx.rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 190)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 228, 118)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(125, 255, 199)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(118, 182, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(219, 144, 255)),
})

local titles: { [string]: Types.TitleDef } = {}
for _, title in Config.Titles do
	titles[title.id] = title
end

function Fx.title(id: string): Types.TitleDef?
	return titles[id]
end

function Fx.odds(chance: number): string
	local digits = tostring(chance)
	while true do
		local formatted, groups = digits:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if groups == 0 then
			return "1 in " .. digits
		end
		digits = formatted
	end
end

function Fx.part(
	name: string,
	size: Vector3,
	frame: CFrame,
	color: Color3,
	transparency: number
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Transparency = transparency
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CastShadow = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	return part
end

function Fx.pivot(name: string, frame: CFrame, parent: Instance): Part
	local part = Fx.part(name, Vector3.one * 0.1, frame, Fx.white, 1)
	part.Parent = parent
	return part
end

function Fx.attach(parent: BasePart, offset: Vector3): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Position = offset
	attachment.Parent = parent
	return attachment
end

function Fx.weld(part: BasePart, root: BasePart)
	part.Massless = true
	part.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
end

function Fx.tween(object: Instance, info: TweenInfo, goals: { [string]: unknown }): Tween
	local tween = TweenService:Create(object, info, goals)
	tween:Play()
	return tween
end

function Fx.gradient(parent: Instance, primary: Color3, secondary: Color3): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, primary),
		ColorSequenceKeypoint.new(0.43, primary:Lerp(Fx.white, 0.75)),
		ColorSequenceKeypoint.new(0.62, secondary),
		ColorSequenceKeypoint.new(1, primary),
	})
	gradient.Parent = parent
	return gradient
end

function Fx.light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

function Fx.particles(
	parent: Instance,
	texture: string,
	color: ColorSequence,
	rate: number,
	life: NumberRange,
	speed: NumberRange,
	size: NumberSequence
): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = color
	emitter.Brightness = 1.5
	emitter.LightEmission = 0.85
	emitter.LightInfluence = 0
	emitter.Rate = rate
	emitter.Enabled = rate > 0
	emitter.Lifetime = life
	emitter.Speed = speed
	emitter.Size = size
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.16),
		NumberSequenceKeypoint.new(0.6, 0.32),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rotation = NumberRange.new(-180, 180)
	emitter.RotSpeed = NumberRange.new(-45, 45)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Parent = parent
	return emitter
end

function Fx.beam(
	a: Attachment,
	b: Attachment,
	color: ColorSequence,
	width0: number,
	width1: number
): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.Width0 = width0
	beam.Width1 = width1
	beam.Color = color
	beam.Brightness = 1.5
	beam.LightEmission = 0.95
	beam.LightInfluence = 0
	beam.Segments = 6
	beam.FaceCamera = true
	beam.Parent = a
	return beam
end

return Fx
