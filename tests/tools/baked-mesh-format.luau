--!strict

local Format = require("../../src/shared/Mesh/MeshFormat")
local data = {
	version = 1,
	origin = { 100, 12, -50 },
	quantum = 0.25,
	vertices = { -4, 0, 2, 4, 0, 2, 0, 8, -6, 1, 4, 3 },
	indices = { 1, 2, 3, 4, 1, 3 },
	colors = { 0x112233, 0xFEDCBA, 0x00BBDD },
	vertexColors = { 1, 2, 3, 2 },
}
local low, high = Format.bounds(data)
assert(table.concat(low, ",") == "-1,0,-1.5")
assert(table.concat(high, ",") == "1,2,0.75")
assert(table.concat({ Format.triangleColors(data, 4) }, ",") == "2,1,3")
local faceData = {
	version = 1,
	origin = data.origin,
	quantum = data.quantum,
	vertices = data.vertices,
	indices = data.indices,
	colors = data.colors,
	faceColors = { 1, 3 },
}
Format.bounds(faceData)
assert(table.concat({ Format.triangleColors(faceData, 4) }, ",") == "3,3,3")
data.indices[2] = 0
assert(not pcall(Format.bounds, data), "Vertex index zero accepted")
data.indices[2] = 2
faceData.faceColors[2] = 4
assert(not pcall(Format.bounds, faceData), "Unknown palette entry accepted")
print("Baked mesh format smoke passed")
