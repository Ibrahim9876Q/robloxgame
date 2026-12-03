--!strict
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Primitives)
local Textures = require(script.Parent.Textures)

local Air = {}

type Step = (number) -> ()

function Air.layer(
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
			NumberSequenceKeypoint.new(1, diameter),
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

function Air.orbit(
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

function Air.clearNearCamera(
	emitter: ParticleEmitter,
	anchor: Attachment,
	steps: { Step },
	radius: number
)
	local near = radius * radius
	local far = (radius + 0.8) ^ 2
	table.insert(steps, function()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local delta = anchor.WorldPosition - camera.CFrame.Position
		local distance = delta:Dot(delta)
		if emitter.Enabled and distance < near then
			emitter.Enabled = false
			emitter:Clear()
		elseif not emitter.Enabled and distance > far then
			emitter.Enabled = true
		end
	end)
end

return Air
