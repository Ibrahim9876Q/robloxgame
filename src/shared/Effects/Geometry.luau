--!strict
local Fx = require(script.Parent.Primitives)

local Geometry = {}

export type Circle = {
	points: { Attachment },
	beams: { Beam },
	span: number,
	width: number,
}

local function point(angle: number, radius: number): CFrame
	local sin, cos = math.sin(angle), math.cos(angle)
	local pos = Vector3.new(cos * radius, 0, sin * radius)
	return CFrame.fromMatrix(pos, Vector3.new(-sin, 0, cos), Vector3.yAxis)
end

function Geometry.resize(circle: Circle, radius: number, angle: number, plane: CFrame)
	local step = math.pi * 2 / #circle.beams
	local arc = step * circle.span
	local tangent = 4 / 3 * math.tan(arc / 4) * radius
	for i, beam in circle.beams do
		local start = (i - 1) * step + angle
		circle.points[i * 2 - 1].CFrame = plane * point(start, radius)
		circle.points[i * 2].CFrame = plane * point(start + arc, radius)
		beam.CurveSize0 = tangent
		beam.CurveSize1 = tangent
		beam.Width0 = circle.width
		beam.Width1 = circle.width
	end
end

function Geometry.circle(
	pivot: BasePart,
	color: ColorSequence,
	count: number,
	span: number,
	width: number,
	opacity: number
): Circle
	local circle: Circle = {
		points = table.create(count * 2),
		beams = table.create(count),
		span = span,
		width = width,
	}
	local transparency = NumberSequence.new(1 - opacity)
	for i = 1, count do
		local a = Fx.attach(pivot, Vector3.zero)
		local b = Fx.attach(pivot, Vector3.zero)
		circle.points[i * 2 - 1] = a
		circle.points[i * 2] = b
		local beam = Fx.beam(a, b, color, width, width)
		beam.Transparency = transparency
		beam.Segments = if count <= 4 then 14 else 5
		circle.beams[i] = beam
	end
	return circle
end

export type Bolt = { points: { Attachment }, strokes: { Beam } }

function Geometry.bolt(root: BasePart, color: ColorSequence, segments: number, width: number): Bolt
	local bolt: Bolt = { points = table.create(segments + 1), strokes = table.create(segments) }
	bolt.points[1] = Fx.attach(root, Vector3.zero)
	for i = 1, segments do
		local tip = Fx.attach(root, Vector3.zero)
		bolt.points[i + 1] = tip
		local beam = Fx.beam(bolt.points[i], tip, color, width, width * 0.75)
		beam.Segments = 1
		bolt.strokes[i] = beam
	end
	return bolt
end

function Geometry.strike(bolt: Bolt, start: Vector3, finish: Vector3, jitter: number, rng: Random)
	bolt.points[1].Position = start
	for i = 2, #bolt.points - 1 do
		bolt.points[i].Position = start:Lerp(finish, (i - 1) / (#bolt.points - 1))
			+ Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
				* jitter
	end
	bolt.points[#bolt.points].Position = finish
end

return Geometry
