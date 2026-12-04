--!strict

local Landforms = require(script.Parent.LayoutLandforms)

local Heights = {}
Heights.cell = 4
local TAU = math.pi * 2
local HALF_CELL = Heights.cell / 2

type Grid = { [number]: { [number]: number } }
export type Profile = {
	floor: number,
	base: number,
	half: number,
	rings: { { Vector3 } },
	rim: { number },
	raw: Grid,
	columns: Grid,
	caps: Grid,
}

function Heights.new(floor: number, base: number, half: number, rings: { { Vector3 } }): Profile
	local rim = {}
	for index, point in rings[#rings] do
		rim[index] = math.sqrt(point.X * point.X + point.Z * point.Z)
	end
	return {
		floor = floor,
		base = base,
		half = half,
		rings = rings,
		rim = rim,
		raw = {},
		columns = {},
		caps = {},
	}
end

local function bearing(profile: Profile, x: number, z: number): (number, number, number)
	local sector = math.atan2(z, x) % TAU / TAU * #profile.rim
	local index = math.floor(sector) % #profile.rim + 1
	return index, index % #profile.rim + 1, sector % 1
end

function Heights.inset(profile: Profile, x: number, z: number): number
	local a, b, t = bearing(profile, x, z)
	local blend = t * t * (3 - 2 * t)
	local shore = profile.rim[a] + (profile.rim[b] - profile.rim[a]) * blend
	local ragged = math.noise(x / 42 + profile.floor, z / 42 - 1.3) * 6
	return shore + ragged - math.sqrt(x * x + z * z)
end

local function hill(
	x: number,
	z: number,
	centerX: number,
	centerZ: number,
	radius: number,
	height: number
): number
	local dx, dz = (x - centerX) / radius, (z - centerZ) / radius
	local weight = math.max(0, 1 - dx * dx - dz * dz)
	return height * weight * weight
end

local function design(profile: Profile, x: number, z: number): number
	if math.max(math.abs(x), math.abs(z)) <= profile.half then
		if profile.floor == 1 then
			return profile.base
		end
		local otherZ = if profile.floor == 2 then 29 else -58
		return profile.base + hill(x, z, -48, -45, 25, 8) + hill(x, z, 60, otherZ, 23.5, 7.4)
	end

	local column, nextColumn, blend = bearing(profile, x, z)
	local rings = profile.rings
	local outer = rings[#rings]
	local y = outer[column].Y + (outer[nextColumn].Y - outer[column].Y) * blend
	local point = Vector3.new(x, profile.base, z)
	for row = 1, #rings - 1 do
		local a, b = rings[row][column], rings[row][nextColumn]
		local c, d = rings[row + 1][column], rings[row + 1][nextColumn]
		local height = Landforms.triangleHeight(point, a, b, c)
			or Landforms.triangleHeight(point, b, d, c)
		if height then
			y = height
			break
		end
	end

	local inset = Heights.inset(profile, x, z)
	local angle = math.atan2(z, x)
	local crown = math.max(0, (math.sin(angle * 6 + profile.floor * 1.9) - 0.71) / 0.29)
	local ledge = math.max(0, 1 - math.abs(inset - 17) / 22)
	local texture = math.noise(x / 43 + 2.2, z / 43 - profile.floor) * 1.35
	local basin = Landforms.basin(profile.floor)
	local waterBowl = hill(x, z, basin.center.X, basin.center.Z, basin.radius * 1.4, 4.8)
	local crater = if profile.floor == 2 then hill(x, z, -241, 110, 44, 3.2) else 0
	return y + crown * crown * ledge * ledge * 16 + texture - waterBowl - crater
end

function Heights.coordinate(index: number): number
	return index * Heights.cell + HALF_CELL
end

function Heights.index(value: number): number
	return math.floor((value - HALF_CELL) / Heights.cell)
end

local function raw(profile: Profile, x: number, z: number): number
	local row = profile.raw[x]
	if not row then
		row = {}
		profile.raw[x] = row
	end
	local value = row[z]
	if value == nil then
		value = design(profile, Heights.coordinate(x), Heights.coordinate(z))
		row[z] = value
	end
	return value
end

function Heights.column(profile: Profile, x: number, z: number, uncapped: boolean?): number
	local row = profile.columns[x]
	if not row then
		row = {}
		profile.columns[x] = row
	end
	local value = row[z]
	if value == nil then
		local neighbors = raw(profile, x - 1, z)
			+ raw(profile, x + 1, z)
			+ raw(profile, x, z - 1)
			+ raw(profile, x, z + 1)
		value = (raw(profile, x, z) * 4 + neighbors) / 8
		row[z] = value
	end
	local caps = if uncapped then nil else profile.caps[x]
	local cap = caps and caps[z]
	return if cap then math.min(value, cap) else value
end

function Heights.cap(profile: Profile, x: number, z: number, maximum: number)
	local row = profile.caps[x]
	if not row then
		row = {}
		profile.caps[x] = row
	end
	row[z] = math.min(row[z] or math.huge, maximum)
end

function Heights.sample(profile: Profile, x: number, z: number): number
	local a, b = Heights.index(x), Heights.index(z)
	local tx, tz =
		(x - Heights.coordinate(a)) / Heights.cell, (z - Heights.coordinate(b)) / Heights.cell
	local v00 = Heights.column(profile, a, b)
	local v10 = Heights.column(profile, a + 1, b)
	local v01 = Heights.column(profile, a, b + 1)
	local v11 = Heights.column(profile, a + 1, b + 1)
	local near, far = v00 + (v10 - v00) * tx, v01 + (v11 - v01) * tx
	return near + (far - near) * tz
end

function Heights.releaseRaw(profile: Profile)
	table.clear(profile.raw)
end

return Heights
