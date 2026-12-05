--!strict

local Landforms = {}
local Mountain = require(script.Parent.FloorTwoLayout)
local UP = Vector3.yAxis
local FULL = math.pi * 2
local MAX_GRADE = math.tan(math.rad(33))
type GradeDistrict = { rise: number, direction: Vector3 }
export type Basin = { center: Vector3, radius: number, color: Color3, depth: number }

local basins: { Basin } = {
	{
		center = Vector3.new(187, 0, 0),
		radius = 27,
		color = Color3.fromRGB(65, 142, 205),
		depth = 18,
	},
	{
		center = Mountain.basin,
		radius = 28,
		color = Color3.fromRGB(76, 165, 219),
		depth = 22,
	},
	{
		center = Vector3.new(0, 440, 233),
		radius = 28,
		color = Color3.fromRGB(150, 109, 229),
		depth = 24,
	},
}

function Landforms.basin(floor: number): Basin
	return basins[floor]
end

local function plateau(districts: { GradeDistrict }, direction: Vector3): (number, number, number)
	local rise, weight, closest = 0, 0, math.pi
	for _, district in districts do
		local difference = math.acos(math.clamp(direction:Dot(district.direction), -1, 1))
		local influence = 1 - math.clamp((math.deg(difference) - 23) / 17, 0, 1)
		rise += district.rise * influence
		weight += influence
		closest = math.min(closest, difference)
	end
	local angle = math.deg(closest)
	return rise / math.max(weight, 1), math.clamp((angle - 25) / 17, 0, 1), angle
end

local function grade(normal: Vector3): number
	return Vector2.new(normal.X, normal.Z).Magnitude / math.abs(normal.Y)
end

-- Relax only faces that are steeper than the walking grade. The inside edge
-- is locked to the plaza plane so the two surfaces share their entire seam.
local function easeSharpFaces(rows: { { Vector3 } }, sides: number)
	for _ = 1, 18 do
		local changed = false
		for band = 1, #rows - 1 do
			for column = 1, sides do
				local nextColumn = column % sides + 1
				local a, b = rows[band][column], rows[band][nextColumn]
				local c, d = rows[band + 1][column], rows[band + 1][nextColumn]
				local steepness = math.max(grade((b - a):Cross(c - a)), grade((d - b):Cross(c - b)))
				if steepness > MAX_GRADE then
					local avg = if band == 1 then a.Y else (a.Y + b.Y + c.Y + d.Y) / 4
					local gain = MAX_GRADE / steepness * 0.995
					local function soften(point: Vector3): Vector3
						return Vector3.new(point.X, avg + (point.Y - avg) * gain, point.Z)
					end
					if band > 1 then
						rows[band][column], rows[band][nextColumn] = soften(a), soften(b)
					end
					rows[band + 1][column], rows[band + 1][nextColumn] = soften(c), soften(d)
					changed = true
				end
			end
		end
		if not changed then
			break
		end
	end
end

function Landforms.rings(
	floor: number,
	center: Vector3,
	radius: number,
	hubHalf: number,
	sides: number,
	districts: { GradeDistrict }
): { { Vector3 } }
	local rows: { { Vector3 } } = { {}, {}, {}, {}, {} }
	local basin = basins[floor]
	for index = 1, sides do
		local angle = (index - 1) * FULL / sides
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local square = hubHalf / math.max(math.abs(direction.X), math.abs(direction.Z))
		local rise, wild, gapAngle = plateau(districts, direction)
		local swell = math.sin(angle * 4 + floor) * 13 + math.cos(angle * 6 - floor) * 8
		local ridge = math.sin(angle * 3 + floor * 1.2) * 8 + math.cos(angle * 7) * 6
		local rim = radius + ridge * 1.25 + math.sin(angle * 10 + floor) * 7
		local ridgeTravel = math.clamp((gapAngle - 19) / 12, 0, 1)
		local ridgeHeight = ridgeTravel ^ 2 * (13 + math.cos(angle * 3 - floor) * 4)
		local distances = {
			square,
			square + (if floor == 1 then 36 else 41),
			if floor == 1 then 187 else 233,
			(if floor == 1 then 221 else 331) + math.sin(angle * 5 + floor) * 4,
			rim,
		}
		local elevation = {
			0,
			rise + wild * swell * 0.42 + ridgeHeight,
			rise + wild * (swell + ridge * 0.4),
			rise + wild * (swell * 0.5 + ridge * 0.33),
			rise + 14 + swell * 0.52 + ridge * 0.57,
		}
		for row, distanceFromHub in distances do
			local point = center + direction * distanceFromHub
			local y = elevation[row]
			if row > 1 then
				local distance = (point - basin.center).Magnitude
				local weight = 1 - math.clamp(distance / (65 + (floor - 1) * 4), 0, 1)
				local blend = weight * weight * (3 - 2 * weight)
				y += (-basin.depth - y) * blend
			end
			rows[row][index] = point + UP * y
		end
	end
	easeSharpFaces(rows, sides)
	return rows
end

function Landforms.triangleHeight(p: Vector3, a: Vector3, b: Vector3, c: Vector3): number?
	local u, v, w = b - a, c - a, p - a
	local determinant = u.X * v.Z - u.Z * v.X
	local s = (w.X * v.Z - w.Z * v.X) / determinant
	local t = (u.X * w.Z - u.Z * w.X) / determinant
	if s >= -0.00001 and t >= -0.00001 and s + t <= 1.00001 then
		return a.Y + u.Y * s + v.Y * t
	end
	return nil
end

return Landforms
