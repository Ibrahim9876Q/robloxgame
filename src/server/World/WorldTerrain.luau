--!strict

local Layout = require(script.Parent.Layout)
local Mountain = require(script.Parent.FloorTwoLayout)
local Heights = require(script.Parent.TerrainHeights)
local Palette = require(script.Parent.TerrainPalette)
local Paving = require(script.Parent.TerrainPaving)

local WorldTerrain = {}
local CELL = Heights.cell
local TILE = 40
local BELOW = 76
local ABOVE = 72

type Column = { top: number, bottom: number, inset: number, shaft: number, material: Enum.Material }
local AIR: Column =
	{ top = 0, bottom = 0, inset = -CELL, shaft = -CELL, material = Enum.Material.Air }
type Patch = { minX: number, minZ: number, maxX: number, maxZ: number }

local function floorLimit(floor: number): number
	return math.ceil((Layout.floors[floor].radius + 42) / CELL)
end

local function shaftDistance(floor: number, x: number, z: number): number
	local nearest = math.huge
	for index, site in Layout.liftSites do
		if floor == index or floor == index + 1 then
			local distance = math.max(math.abs(x - site.X), math.abs(z - site.Y))
			nearest = math.min(nearest, distance - Layout.liftHalf)
		end
	end
	return nearest
end

local function columns(
	floor: number,
	ix: number,
	iz: number,
	nx: number,
	nz: number
): { { Column } }
	local level = Layout.floors[floor]
	local profile = Layout.terrainProfile(floor)
	local data: { { Column } } = table.create(nx)
	for x = 1, nx do
		local px = Heights.coordinate(ix + x - 1)
		local row: { Column } = table.create(nz)
		for z = 1, nz do
			local pz = Heights.coordinate(iz + z - 1)
			local inset = Heights.inset(profile, px, pz)
			if inset <= -CELL / 2 then
				row[z] = AIR
				continue
			end
			local top = Heights.column(profile, ix + x - 1, iz + z - 1)
			-- Taper the underside inward, with irregular rock layers around the
			-- rim. The play surface and vertical lift bores remain independent.
			local thickness = 18 + 43 * math.clamp(inset / level.radius, 0, 1) ^ 0.42
			local rough = math.noise(px / 55 + floor, pz / 55 - 1.4) * 8
			row[z] = {
				top = top,
				bottom = level.center.Y - thickness + rough,
				inset = inset,
				shaft = shaftDistance(floor, px, pz),
				material = Palette.surface(floor, px, pz, inset),
			}
		end
		data[x] = row
	end
	return data
end

local function chunk(
	terrain: Terrain,
	floor: number,
	ix: number,
	iz: number,
	nx: number,
	nz: number
)
	local altitude = Layout.floors[floor].center.Y
	local above = if floor == Mountain.floor then Mountain.headroom else ABOVE
	local minimumY, maximumY = altitude - BELOW, altitude + above
	local ny = (maximumY - minimumY) / CELL
	local material = table.create(nx)
	local occupancy = table.create(nx)
	local data = columns(floor, ix, iz, nx, nz)
	for x, column in data do
		local mX, oX = table.create(ny), table.create(ny)
		for y = 1, ny do
			local cy = minimumY + (y - 0.5) * CELL
			local mY, oY = table.create(nz), table.create(nz)
			for z, cell in column do
				local underside = math.max(0, altitude - cy - 4)
				local edge = cell.inset - underside * 0.27
				local density = math.min(cell.top - cy, cy - cell.bottom, edge, cell.shaft)
				local fill = math.clamp(0.5 + density / CELL, 0, 1)
				oY[z] = fill
				mY[z] = if fill == 0
					then Enum.Material.Air
					elseif cy < cell.top - 8 then (if y % 7 <= 1
						then Enum.Material.Slate
						else Enum.Material.Rock)
					else cell.material
			end
			mX[y], oX[y] = mY, oY
		end
		material[x], occupancy[x] = mX, oX
	end
	local lower = Vector3.new(ix * CELL, minimumY, iz * CELL)
	local upper = Vector3.new((ix + nx) * CELL, maximumY, (iz + nz) * CELL)
	terrain:WriteVoxels(Region3.new(lower, upper), CELL, material, occupancy)
end

function WorldTerrain.write(world: Folder, terrain: Terrain)
	Palette.apply(terrain)
	local count = 0
	for floor in Layout.floors do
		local limit = floorLimit(floor)
		for x = -limit, limit - 1, TILE do
			for z = -limit, limit - 1, TILE do
				if count > 0 then
					task.wait()
				end
				chunk(terrain, floor, x, z, math.min(TILE, limit - x), math.min(TILE, limit - z))
				count += 1
			end
		end
		Heights.releaseRaw(Layout.terrainProfile(floor))
	end
	world:SetAttribute("TerrainChunks", count)
	world:SetAttribute("TerrainResolution", CELL)
	world:SetAttribute("TerrainReady", true)
end

function WorldTerrain.clear(
	world: Folder,
	terrain: Terrain,
	surfaces: Paving.Surfaces,
	probe: Paving.Probe
)
	local written = 0
	for _, allowance in { 0.36, 0.72, 1.35, 2.1 } do
		local tiles: { { [number]: Patch } } = { {}, {}, {} }
		surfaces = Paving.repair(surfaces, probe, function(floor, x, z)
			local limit = floorLimit(floor)
			local key = math.floor((x + limit) / TILE) * 16 + math.floor((z + limit) / TILE)
			local patch = tiles[floor][key]
			if patch then
				patch.minX, patch.maxX = math.min(patch.minX, x), math.max(patch.maxX, x)
				patch.minZ, patch.maxZ = math.min(patch.minZ, z), math.max(patch.maxZ, z)
			else
				tiles[floor][key] = { minX = x, maxX = x, minZ = z, maxZ = z }
			end
		end, allowance)
		local before = written
		for floor, floorTiles in tiles do
			for _, patch in floorTiles do
				chunk(
					terrain,
					floor,
					patch.minX,
					patch.minZ,
					patch.maxX - patch.minX + 1,
					patch.maxZ - patch.minZ + 1
				)
				task.wait()
				written += 1
			end
		end
		if written == before then
			break
		end
	end
	local prior = world:GetAttribute("TerrainRepairChunks")
	world:SetAttribute(
		"TerrainRepairChunks",
		written + (if typeof(prior) == "number" then prior else 0)
	)
end

return WorldTerrain
