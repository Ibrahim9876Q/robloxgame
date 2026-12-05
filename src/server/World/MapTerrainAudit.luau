--!strict

local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Layout = require(script.Parent.Layout)
local Mountain = require(script.Parent.FloorTwoLayout)
local Heights = require(script.Parent.TerrainHeights)
local Paving = require(script.Parent.TerrainPaving)
local WalkSurface = require(script.Parent.MapMesh.WalkSurface)
local MeshData = require(script.Parent.MapMesh.MeshData)
local CELL = Heights.cell
local Audit = {}

local function readColumn(floor: number, x: number, z: number): (number?, Enum.Material)
	local altitude = Layout.floors[floor].center.Y
	local bottom = altitude - 80
	local start = Vector3.new(x * CELL, bottom, z * CELL)
	local above = if floor == Mountain.floor then Mountain.headroom + CELL else 76
	local finish = Vector3.new(start.X + CELL, altitude + above, start.Z + CELL)
	local materials, occupancy = Workspace.Terrain:ReadVoxels(Region3.new(start, finish), CELL)
	for y = #occupancy[1], 1, -1 do
		local fill = occupancy[1][y][1]
		if fill > 0 then
			return bottom + (y - 1 + fill) * CELL, materials[1][y][1]
		end
	end
	return nil, Enum.Material.Air
end

local function checkMesh(world: Instance, failures: { string })
	local geometry = assert(world:FindFirstChild("Geometry"))
	local model = assert(geometry:FindFirstChild("MapMesh"), "Missing polygon landmass")
	assert(world:GetAttribute("TerrainChunks") == nil, "Polygon ground also wrote terrain")
	local triangles = 0
	local colliderCount, visualCount = 0, 0
	local floorParts: { [number]: boolean } = {}
	for _, child in model:GetChildren() do
		assert(
			child:IsA("Part") and child.Anchored and child:GetAttribute("MapMeshChunk"),
			child.Name
		)
		local floor, count = child:GetAttribute("Floor"), child:GetAttribute("Triangles")
		assert(typeof(floor) == "number" and floor >= 1 and floor <= 3, child.Name)
		assert(child.CanQuery == child.CanCollide, child.Name .. " has inconsistent ground queries")
		if child:GetAttribute("MapCollisionTile") == true then
			assert(
				child.Transparency == 1
					and child.CanCollide
					and CollectionService:HasTag(child, "BakedMapFallback"),
				child.Name .. " is an invalid collision tile"
			)
			colliderCount += 1
		else
			assert(
				typeof(count) == "number" and count > 0 and count <= MeshData.chunkLimit,
				child.Name
			)
			assert(not child.CanCollide and child.Transparency == 1, child.Name)
			assert(child:GetAttribute("BakedMesh") == "map/" .. child.Name, child.Name)
			assert(CollectionService:HasTag(child, "BakedMeshVisual"), child.Name)
			triangles += count
			visualCount += 1
		end
		floorParts[floor] = floorParts[floor] or child.CanCollide
	end
	assert(floorParts[1] and floorParts[2] and floorParts[3], "Missing polygon collisions")
	assert(
		visualCount > 0
			and triangles == world:GetAttribute("MapTriangles")
			and triangles <= MeshData.totalLimit,
		"Polygon triangle budget changed"
	)
	assert(
		colliderCount > 0
			and colliderCount == world:GetAttribute("MapCollisionParts")
			and (tonumber(world:GetAttribute("MapCollisionTiles")) or 0) > 0,
		"Polygon collision budget changed"
	)
	WalkSurface.check(function(floor, x, z)
		local point = Vector3.new(x, Layout.floors[floor].center.Y, z)
		local value = Layout.heightOnFloor(floor, point)
		assert(value == Layout.heightAt(point), "Layout polygon height disagreement")
		return value
	end, Paving.probe(model), failures)
end

function Audit.check(world: Instance, failures: { string })
	assert(world:GetAttribute("GroundReady") == true, "World published before its ground")
	local probe = Paving.mapProbe(world)
	local pavingSamples = Paving.check(Paving.collect(world), probe, failures)
	local fieldSamples = Paving.checkFields(world, probe, failures)
	assert(pavingSamples > 0 and fieldSamples > 0, "Missing terrain clearance samples")
	print(`[Map audit] {pavingSamples} paving and {fieldSamples} field clearance samples`)
	if world:GetAttribute("GroundMode") == "Mesh" then
		checkMesh(world, failures)
		return
	end
	assert(world:GetAttribute("GroundMode") == "Terrain", "Missing ground mode")
	assert(world:GetAttribute("TerrainReady") == true, "Missing cosmic Terrain fallback")
	assert(world:GetAttribute("TerrainResolution") == CELL, "Missing terrain resolution")
	local chunks = world:GetAttribute("TerrainChunks")
	assert(typeof(chunks) == "number" and chunks > 3, "Expected chunked terrain writes")

	for floor, level in Layout.floors do
		local minimum, maximum = math.huge, -math.huge
		local used: { [Enum.Material]: boolean } = {}
		local profile = Layout.terrainProfile(floor)
		for _, range in { 0, 0.24, 0.47, 0.63, 0.78, 0.86 } do
			for angle = 0, if range == 0 then 0 else 23 do
				local heading = angle * math.pi / 12
				local distance = level.radius * range
				local ix = math.floor(math.cos(heading) * distance / CELL)
				local iz = math.floor(math.sin(heading) * distance / CELL)
				local point =
					Vector3.new(Heights.coordinate(ix), level.center.Y, Heights.coordinate(iz))
				local expected = Layout.heightOnFloor(floor, point)
				if
					expected
					and Heights.inset(profile, point.X, point.Z) >= 22
					and not Layout.hole(floor, point, CELL)
				then
					local actual, material = readColumn(floor, ix, iz)
					if
						not actual
						or math.abs(actual - expected) > 0.08
						or Layout.heightAt(point) ~= expected
					then
						table.insert(
							failures,
							`Floor {floor} written height disagrees with Layout at {point}`
						)
					else
						minimum, maximum = math.min(minimum, actual), math.max(maximum, actual)
						used[material] = true
					end
				end
			end
		end
		local count = 0
		for _ in used do
			count += 1
		end
		if maximum - minimum < 24 or count < 5 then
			table.insert(
				failures,
				`Floor {floor} has insufficient terrain relief or palette variation`
			)
		end
		for index, site in Layout.liftSites do
			if floor ~= index and floor ~= index + 1 then
				continue
			end
			for _, dx in { -2, 2 } do
				for _, dz in { -2, 2 } do
					local ix, iz =
						math.floor((site.X + dx) / CELL), math.floor((site.Y + dz) / CELL)
					if readColumn(floor, ix, iz) then
						table.insert(failures, `Floor {floor} writes terrain inside lift {index}`)
					end
				end
			end
		end
		local outside = math.ceil((level.radius + 35) / CELL) - 1
		if readColumn(floor, outside, outside) then
			table.insert(failures, `Floor {floor} has terrain beyond the shoreline`)
		end
	end
end

return Audit
