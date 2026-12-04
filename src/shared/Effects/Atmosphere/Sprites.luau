--!strict

local Fx = require(script.Parent.Parent.Primitives)
local Textures = require(script.Parent.Parent.Textures)

local Sprites = {}
type Options = {
	color: ColorSequence,
	width: NumberSequence,
	fallback: string,
	mode: string,
	rate: number,
	enabled: boolean,
	lifetime: NumberRange,
	speed: NumberRange,
	transparency: NumberSequence,
}
type Emit = (Instance, string?, Options) -> ParticleEmitter

local function readModule(module: Instance?): { [string]: unknown }?
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok or typeof(result) ~= "table" then
		return nil
	end
	return result
end

local flipbookModule = readModule(script.Parent.Parent:FindFirstChild("Flipbook"))
local assetsModule = readModule(script.Parent.Parent.Parent.Config:FindFirstChild("Assets"))
local emitterConstructor = flipbookModule and flipbookModule.emitter
local emit = if typeof(emitterConstructor) == "function" then emitterConstructor :: Emit else nil
local sheets = assetsModule and assetsModule.Flipbooks
local flipbookSheets = if typeof(sheets) == "table" then sheets :: { [string]: unknown } else {}

local function sheet(name: string): string?
	local entry = flipbookSheets[name]
	if typeof(entry) ~= "table" then
		return nil
	end
	local id = (entry :: { body: unknown }).body
	return if typeof(id) == "string" and id ~= "" then id else nil
end

local fade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.17, 0.25),
	NumberSequenceKeypoint.new(0.72, 0.43),
	NumberSequenceKeypoint.new(1, 1),
})

function Sprites.make(
	parent: Part | Attachment,
	kind: "Fireflies" | "Rising Wisps" | "Petals" | "Spiral Motes",
	color: ColorSequence,
	rate: number,
	radius: number?
): ParticleEmitter
	local petal = kind == "Petals"
	local wisp = kind == "Rising Wisps"
	local size = if petal
		then NumberSequence.new(0.43, 0.23)
		elseif wisp then NumberSequence.new(0.95, 1.6)
		else NumberSequence.new(0.34, 0.14)
	local life = if petal
		then NumberRange.new(4, 7)
		elseif wisp then NumberRange.new(2.5, 4.5)
		else NumberRange.new(2, 4)
	local speed = if petal
		then NumberRange.new(2.2, 4.2)
		elseif wisp then NumberRange.new(2.8, 4.8)
		else NumberRange.new(0.65, 2.8)
	local staging = Instance.new("Attachment")
	local emitter: ParticleEmitter
	local image = if petal then sheet("petal") elseif wisp then sheet("wisp") else nil
	-- Create unparented until its settings and distance policy are complete.
	if image and emit then
		emitter = emit(staging, image, {
			color = color,
			width = if petal then NumberSequence.new(0.86, 0.46) else NumberSequence.new(1.9, 3.2),
			fallback = if wisp then Fx.smoke else Fx.spark,
			mode = "Loop",
			rate = rate,
			enabled = false,
			lifetime = life,
			speed = speed,
			transparency = fade,
		})
	else
		local texture = if wisp then Fx.smoke elseif petal then Fx.soft else Fx.spark
		emitter = Fx.particles(staging, texture, color, 0, life, speed, size)
		emitter.Rate = rate
		if wisp then
			Textures.bind(emitter, "wisp")
		end
	end
	emitter.Name = kind
	emitter.LightEmission = if wisp then 0.52 else 0.78
	emitter.Brightness = if wisp then 0.65 else 1
	emitter.Transparency = fade
	emitter.SpreadAngle = if petal
		then Vector2.new(26, 30)
		elseif wisp then Vector2.new(18, 18)
		else Vector2.new(77, 77)
	emitter.EmissionDirection = if petal then Enum.NormalId.Bottom else Enum.NormalId.Top
	emitter.Acceleration = if petal
		then Vector3.new(0.85, -0.55, 0.25)
		elseif wisp then Vector3.new(0.43, 0.45, 0)
		else Vector3.new(0, 0.4, 0)
	emitter.Rotation = NumberRange.new(-180, 180)
	emitter.RotSpeed = if petal then NumberRange.new(-96, 96) else NumberRange.new(-34, 34)
	if parent:IsA("BasePart") then
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	emitter:SetAttribute("AmbientRadius", radius or 250)
	emitter.Parent = parent
	staging:Destroy()
	return emitter
end

Sprites.usesPetalSheet = emit ~= nil and sheet("petal") ~= nil

return Sprites
