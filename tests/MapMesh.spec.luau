--!strict
-- Run from the repository root with lune run tests/MapMesh.spec.luau.

local r = require("@lune/roblox")
local fixture = require("./tools/WorldFixture")
local modules, load = fixture.worldModules, fixture.load
local MapMesh = load(modules.MapMesh)
local Paving = load(modules.TerrainPaving)

fixture.services.Players.CharacterAutoLoads = false
fixture.denyEditable(10000)
local result, message = MapMesh.tryBuild(function(model, heights, physics)
	assert(model.Parent == nil)
	local probe = Paving.probe(model)
	for floor = 1, 3 do
		-- Compare the independent samplers inside a slab. The shaft edges are tested below.
		local point = r.Vector3.new(0.37, (floor - 1) * 220, 0.61)
		local render = assert(heights(floor, point.X, point.Z))
		local ground = assert(physics(point))
		assert(math.abs(assert(probe(point)) - ground) < 0.001)
		assert(math.abs(render - ground) < 1.4)
	end
end)
assert(result, message)
assert(result.triangles > 0 and result.collisionParts > 0 and #fixture.writes == 0)
local anchor = result.model:FindFirstChild("floor1_surface01")
assert(anchor and anchor.Transparency == 1 and not anchor.CanCollide and not anchor.CanQuery)
assert(anchor:GetAttribute("BakedMesh") == "map/floor1_surface01")
assert(fixture.services.CollectionService:HasTag(anchor, "BakedMeshVisual"))
result.model:Destroy()

local rejected, invalid = MapMesh.tryBuild(function()
	error("mock physics blocked the paving")
end)
assert(not rejected and invalid:find("mock physics blocked the paving", 1, true))

local function chunk(floor: number)
	return {
		version = 1,
		floor = floor,
		kind = "surface",
		origin = { 8, (floor - 1) * 220 + 4, -3 },
		quantum = 0.05,
		vertices = { 0, 0, 0, 0, 0, 80, 80, 20, 0, 80, 20, 80 },
		indices = { 1, 2, 3, 3, 2, 4 },
		colors = { 0x625CA5, 0x4D72A4 },
		faceColors = { 1, 2 },
		collidable = true,
		emissive = false,
	}
end
fixture.setMapChunks({
	floor1_surface01 = chunk(1),
	floor2_surface01 = chunk(2),
	floor3_surface01 = chunk(3),
}, {
	floor1_collision001 = { floor = 1, boxes = { 72, 0, -80, 3, 3, 0, 0 } },
	floor2_collision001 = { floor = 2, boxes = { 10, 220, -1, 3, 3, 0, 0 } },
	floor3_collision001 = { floor = 3, boxes = { 10, 440, -1, 3, 3, 0, 0 } },
})
local blocked, problem = MapMesh.tryBuild(function()
	error("A collider inside a shaft must not reach validation")
end)
assert(not blocked and problem:find("spans lift 1", 1, true))
local _, _, attempts = fixture.meshStats()
assert(attempts == 0 and not fixture.services.Workspace.MapMesh and #fixture.writes == 0)
print("MapMesh: client anchors, primitive collision, heights, shaft rejection, and rollback passed")
