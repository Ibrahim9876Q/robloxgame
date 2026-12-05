--!strict

local Mountain = {}
Mountain.floor = 2
Mountain.base = 220
Mountain.headroom = 96
Mountain.width = 14
Mountain.entry = Vector3.new(42, 220, -67)
Mountain.prime = Vector2.new(-70, -48)
Mountain.primeEntry = Vector2.new(-42, -55)
Mountain.basin = Vector3.new(4, 220, 140)

export type Terrace = {
	id: "starfall_isle" | "storm_spire" | "lunar_crater" | "comet_reach" | "rift",
	title: string,
	angle: number,
	distance: number,
	rise: number,
}

Mountain.terraces = table.freeze({
	{ id = "starfall_isle", title = "Galaxy", angle = -74, distance = 286, rise = 12 },
	{ id = "storm_spire", title = "Storm Spire", angle = -7, distance = 280, rise = 28 },
	{ id = "lunar_crater", title = "Lunar Crater", angle = 60, distance = 276, rise = 45 },
	{ id = "comet_reach", title = "Comet Reach", angle = 127, distance = 265, rise = 62 },
	{ id = "rift", title = "The Rift", angle = 193, distance = 257, rise = 80 },
} :: { Terrace })

local TERRACE_ENTRY = 82
local FIRST = Mountain.terraces[1]

local function smooth(alpha: number): number
	local t = math.clamp(alpha, 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function polar(radius: number, angle: number, y: number): Vector3
	local bearing = math.rad(angle)
	return Vector3.new(radius * math.cos(bearing), y, radius * math.sin(bearing))
end

local function ridge(angle: number, shelf: number): (number, number)
	for i, a in Mountain.terraces do
		local b = Mountain.terraces[i + 1] or FIRST
		local endAngle = b.angle + (if i == #Mountain.terraces then 360 else 0)
		if angle <= endAngle then
			local span = endAngle - a.angle
			local t = (angle - a.angle) / span
			local grade = smooth((angle - a.angle - shelf) / (span - shelf * 2))
			return lerp(a.rise, b.rise, grade), lerp(a.distance, b.distance, t) - TERRACE_ENTRY
		end
	end
	error("Mountain bearing must be wrapped to one turn")
end

-- The route contours wrap once around the arrival plaza. Wide outer shelves
-- keep the activity courtyards level while the inside edge drops to the plaza.
function Mountain.relief(x: number, z: number): number
	local radius = math.sqrt(x * x + z * z)
	local angle = (math.deg(math.atan2(z, x)) - FIRST.angle) % 360 + FIRST.angle
	local _, track = ridge(angle, 0)
	local terrace = smooth((radius - track - 6) / 64)
	local height = ridge(angle, lerp(8, 23, terrace))
	local shoulder = smooth((radius - 104) / (track - 120))
	local rim = smooth((radius - 316) / 95)
	local crags = math.noise(x / 49, z / 49, 14) * 20
	local basinDistance = (Vector2.new(x, z) - Vector2.new(Mountain.basin.X, Mountain.basin.Z)).Magnitude
	return lerp(-24, height * shoulder + rim * (crags - 12), smooth(basinDistance / 30))
end

function Mountain.point(index: number, progress: number): Vector3
	local destination = Mountain.terraces[index]
	if index == 1 then
		local delta = Mountain.entry
		local entryAngle = math.deg(math.atan2(delta.Z, delta.X))
		local radius = Vector2.new(delta.X, delta.Z).Magnitude
		return polar(
			lerp(radius, destination.distance - TERRACE_ENTRY, progress),
			lerp(entryAngle, destination.angle, smooth(progress)),
			Mountain.base + destination.rise * smooth((progress - 0.14) / 0.62)
		)
	end
	local previous = Mountain.terraces[index - 1]
	local angle = lerp(previous.angle, destination.angle, progress)
	local height, radius = ridge(angle, 8)
	return polar(radius, angle, Mountain.base + height)
end

return table.freeze(Mountain)
