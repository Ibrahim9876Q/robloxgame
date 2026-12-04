--!strict
local Config = require("./SharedModules").Config
local Format = require("../src/shared/Mesh/MeshFormat")

local meshRoot = "../src/shared/Mesh/Data/vfx/"
local count, triangles = 0, 0
for _, title in Config.Titles do
	if title.order < 16 then
		continue
	end
	local pairTriangles = 0
	for _, piece in { "hero", "detail" } do
		local name = "title_" .. title.id .. "_" .. piece
		local mesh: Format.Data = require(meshRoot .. name)
		local low, high = Format.bounds(mesh)
		assert(mesh.collidable == false, name .. " must be visual only")
		assert(
			mesh.emissive == (title.id ~= "event_horizon" or piece ~= "detail"),
			name .. " has the wrong material flags"
		)
		assert(
			low[1] < high[1] and low[2] < high[2] and low[3] < high[3],
			name .. " has empty bounds"
		)
		local pieceTriangles = #mesh.indices / 3
		assert(pieceTriangles <= 1950, name .. " exceeds its triangle budget")
		pairTriangles += pieceTriangles
	end
	assert(pairTriangles <= 2300, title.id .. " exceeds its combined mesh budget")
	count += 1
	triangles += pairTriangles
end
assert(count == 7)
print(string.format("Title aura meshes: %d pairs, %d validated triangles", count, triangles))
