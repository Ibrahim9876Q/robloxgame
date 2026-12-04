--!strict

local Spatial = {}

function Spatial.islandScore(x: number, y: number, z: number, radius: number): number
	local flat = (x * x + z * z) / (radius * radius)
	if flat > 1 or y < -9 or y > 64 then
		return math.huge
	end
	return flat + (y / 64) ^ 2
end

function Spatial.nearIsland(x: number, y: number, z: number, radius: number, range: number): boolean
	local edge = math.max(0, math.sqrt(x * x + z * z) - radius)
	-- Ambient objects can be anywhere from 8 to 50 studs above the island datum.
	local height = math.max(8 - y, y - 50, 0)
	return height <= 115 and edge * edge + height * height <= range * range
end

function Spatial.reserve(total: number, limit: number, ambientLimit: number): (number, number)
	-- Leave room for the engine to round individual Rate properties to floats.
	local scale = if total > limit then (limit - 0.005) / total else 1
	return scale, math.clamp(limit - total, 0, ambientLimit)
end

return Spatial
