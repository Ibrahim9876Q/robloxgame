--!strict

local Format = require(game:GetService("ReplicatedStorage").Shared.Mesh.MeshFormat)

local MeshData = {}
MeshData.chunkLimit = 5000
MeshData.totalLimit = 30000

export type Chunk = {
	name: string,
	floor: number,
	kind: string,
	vertices: { Vector3 },
	indices: { number },
	collidable: boolean,
}
type Triangle = {
	x: number,
	y: number,
	z: number,
	ax: number,
	ay: number,
	az: number,
	bx: number,
	by: number,
	bz: number,
}
type Grid = { [number]: { [number]: { Triangle } } }
local CELL = 12
local EDGE_TOLERANCE = 0.00005

local function integer(value: unknown, minimum: number, maximum: number): boolean
	return type(value) == "number" and value >= minimum and value <= maximum and value % 1 == 0
end

function MeshData.decode(name: string, value: unknown): Chunk
	assert(type(value) == "table", name .. " must return a chunk table")
	local source = value :: Format.Data & {
		floor: number,
		kind: string,
		collidable: boolean,
		emissive: boolean,
	}
	Format.bounds(source)
	assert(integer(source.floor, 1, 3), name .. " has an invalid floor")
	assert(
		source.kind == "surface"
			or source.kind == "cliff"
			or source.kind == "crystal"
			or source.kind == "seam",
		name .. " has an invalid kind"
	)
	assert(
		type(source.collidable) == "boolean" and type(source.emissive) == "boolean",
		name .. " is missing its render flags"
	)
	assert(
		source.collidable == (source.kind == "surface"),
		name .. " collision does not match its kind"
	)
	local xyz = assert(source.origin, name .. " has no origin")
	local quantum = source.quantum
	assert(quantum <= 0.1, name .. " has an invalid quantum")
	local faces, count = #source.indices / 3, #source.vertices / 3
	assert(faces <= MeshData.chunkLimit and count <= faces * 3, name .. " exceeds the chunk budget")

	local vertices: { Vector3 } = table.create(count)
	local origin = Vector3.new(xyz[1], xyz[2], xyz[3])
	local altitude = (source.floor - 1) * 220
	for i = 1, #source.vertices, 3 do
		local point = origin
			+ quantum
				* Vector3.new(source.vertices[i], source.vertices[i + 1], source.vertices[i + 2])
		assert(
			math.abs(point.X) < 480
				and math.abs(point.Z) < 480
				and point.Y >= altitude - 145
				and point.Y <= altitude + 93,
			name .. " extends outside its floor"
		)
		table.insert(vertices, point)
	end
	for i = 1, #source.indices, 3 do
		local a, b, c =
			vertices[source.indices[i]],
			vertices[source.indices[i + 1]],
			vertices[source.indices[i + 2]]
		assert((b - a):Cross(c - a).Magnitude > 0.00001, name .. " has a degenerate triangle")
	end
	return {
		name = name,
		floor = source.floor,
		kind = source.kind,
		vertices = vertices,
		indices = source.indices,
		collidable = source.collidable,
	}
end

export type Height = (number, number, number) -> number?

function MeshData.heightSampler(chunks: { Chunk }): Height
	local grids: { Grid } = { {}, {}, {} }
	for _, chunk in chunks do
		if not chunk.collidable then
			continue
		end
		local grid = grids[chunk.floor]
		for i = 1, #chunk.indices, 3 do
			local a, b, c =
				chunk.vertices[chunk.indices[i]],
				chunk.vertices[chunk.indices[i + 1]],
				chunk.vertices[chunk.indices[i + 2]]
			local edgeA, edgeB = b - a, c - a
			local det = edgeA.X * edgeB.Z - edgeB.X * edgeA.Z
			-- An upward-facing Roblox triangle winds clockwise in the XZ plane.
			if det >= -0.00001 then
				continue
			end
			local triangle: Triangle = {
				x = a.X,
				y = a.Y,
				z = a.Z,
				ax = edgeA.X / det,
				ay = edgeA.Y,
				az = edgeA.Z / det,
				bx = edgeB.X / det,
				by = edgeB.Y,
				bz = edgeB.Z / det,
			}
			for x = math.floor((math.min(a.X, b.X, c.X) - EDGE_TOLERANCE) / CELL), math.floor((math.max(a.X, b.X, c.X) + EDGE_TOLERANCE) / CELL) do
				local row = grid[x] or {}
				grid[x] = row
				for z = math.floor((math.min(a.Z, b.Z, c.Z) - EDGE_TOLERANCE) / CELL), math.floor((math.max(a.Z, b.Z, c.Z) + EDGE_TOLERANCE) / CELL) do
					local cell = row[z] or {}
					row[z] = cell
					table.insert(cell, triangle)
				end
			end
		end
	end
	return function(floor, x, z)
		local row = grids[floor][math.floor(x / CELL)]
		local triangles = row and row[math.floor(z / CELL)]
		if not triangles then
			return nil
		end
		local found: number? = nil
		for _, triangle in triangles do
			local dx, dz = x - triangle.x, z - triangle.z
			local s = dx * triangle.bz - dz * triangle.bx
			local t = triangle.ax * dz - triangle.az * dx
			if s >= -EDGE_TOLERANCE and t >= -EDGE_TOLERANCE and s + t <= 1 + EDGE_TOLERANCE then
				local y = triangle.y + s * triangle.ay + t * triangle.by
				found = math.max(found or -math.huge, y)
			end
		end
		return found
	end
end

return MeshData
