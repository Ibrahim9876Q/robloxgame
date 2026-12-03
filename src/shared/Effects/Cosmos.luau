--!strict
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local Cosmos = {}

function Cosmos.near(position: Vector3, distance: number): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local offset = camera.CFrame.Position - position
	return offset:Dot(offset) < distance * distance
end

function Cosmos.orb(
	parent: Instance,
	name: string,
	frame: CFrame,
	size: number,
	color: Color3,
	alpha: number
): Part
	local part = Fx.part(name, Vector3.one * size, frame, color, alpha)
	part.Shape = Enum.PartType.Ball
	part.Parent = parent
	return part
end

function Cosmos.sparks(
	parent: Instance,
	color: ColorSequence,
	count: number,
	speed: number,
	size: number
): ParticleEmitter
	local emitter = Fx.particles(
		parent,
		Fx.spark,
		color,
		0,
		NumberRange.new(0.35, 0.85),
		NumberRange.new(speed * 0.45, speed),
		NumberSequence.new(size, 0.02)
	)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter:Emit(if Motion.isReduced() then math.ceil(count * 0.4) else count)
	return emitter
end

local waveMask: { NumberSequence } = {}
for i = 0, 16 do
	waveMask[i] = NumberSequence.new(0.08 + 0.92 * i / 16)
end

function Cosmos.wave(
	pivot: BasePart,
	color: ColorSequence,
	from: number,
	to: number,
	duration: number,
	width: number,
	plane: CFrame?
)
	local waveOwner = Fx.pivot("ExpandingWave", pivot.CFrame, pivot)
	local wave = Geometry.circle(waveOwner, color, 4, 1, width, 0.9)
	local start = os.clock()
	local relative = plane or CFrame.identity
	Debris:AddItem(waveOwner, duration + 0.1)
	Motion.watch(waveOwner, 36, function(t)
		local p = math.clamp((t - start) / duration, 0, 1)
		local radius = from + (to - from) * (1 - (1 - p) ^ 2)
		waveOwner.CFrame = pivot.CFrame
		wave.width = width * (1 - p * 0.82)
		Geometry.resize(wave, radius, 0, relative)
		local mask = waveMask[math.round(p * 16)]
		for _, beam in wave.beams do
			beam.Transparency = mask
		end
	end)
end

function Cosmos.trail(part: BasePart, color: ColorSequence, width: number, duration: number): Trail
	local trail = Instance.new("Trail")
	trail.Attachment0 = Fx.attach(part, Vector3.xAxis * width * 0.5)
	trail.Attachment1 = Fx.attach(part, -Vector3.xAxis * width * 0.5)
	trail.Color = color
	trail.Lifetime = duration
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.MinLength = 0.13
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0.06, 1)
	trail.Parent = part
	return trail
end

function Cosmos.column(
	pivot: BasePart,
	color: ColorSequence,
	width: number,
	offset: Vector3
): (Beam, Attachment)
	local bottom = Fx.attach(pivot, offset)
	local tip = Fx.attach(pivot, offset)
	local beam = Fx.beam(bottom, tip, color, width, width * 0.55)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.28, 0.49),
		NumberSequenceKeypoint.new(1, 1),
	})
	return beam, tip
end

-- A tapered arc uses the circle's attachments but packs consecutive beams into a partial turn.
function Cosmos.arc(
	pivot: BasePart,
	palette: ColorSequence,
	fraction: number,
	opacity: number
): Geometry.Circle
	local arc = Geometry.circle(pivot, palette, 3, fraction, 0.1, opacity)
	for _, beam in arc.beams do
		beam.FaceCamera = true
		beam.Segments = 12
	end
	return arc
end

function Cosmos.sweep(
	arc: Geometry.Circle,
	radius: number,
	start: number,
	plane: CFrame,
	width: number
)
	local step = math.pi * 2 * arc.span / #arc.beams
	local tangent = 4 / 3 * math.tan(step / 4) * radius
	for i, beam in arc.beams do
		local a, b = start + (i - 1) * step, start + i * step
		local sa, ca, sb, cb = math.sin(a), math.cos(a), math.sin(b), math.cos(b)
		arc.points[i * 2 - 1].CFrame = plane
			* CFrame.fromMatrix(
				Vector3.new(ca * radius, 0, sa * radius),
				Vector3.new(-sa, 0, ca),
				Vector3.yAxis
			)
		arc.points[i * 2].CFrame = plane
			* CFrame.fromMatrix(
				Vector3.new(cb * radius, 0, sb * radius),
				Vector3.new(-sb, 0, cb),
				Vector3.yAxis
			)
		beam.CurveSize0 = tangent
		beam.CurveSize1 = tangent
		beam.Width0 = math.max(0.018, math.sin((i - 1) / #arc.beams * math.pi) * width)
		beam.Width1 = math.max(0.018, math.sin(i / #arc.beams * math.pi) * width)
	end
end

return Cosmos
