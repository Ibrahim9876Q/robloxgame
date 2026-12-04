--!strict
-- Run from repo root with lune run tests/WorldMap.spec.luau [fallback].
local r = require("@lune/roblox")
local fixture = require("./tools/WorldFixture")
local services = fixture.services
local worldModules = fixture.worldModules
local systems = fixture.systems
local load = fixture.load
local writes = fixture.writes
local waitingPlayer = fixture.waitingPlayer

local builder = load(systems.WorldBuilder)
fixture.denyEditable(10000)
builder.init()
assert(services.Workspace.World == nil, "World published before its terrain")
assert(not services.Players.CharacterAutoLoads, "Spawning enabled before terrain is ready")
builder.start()
local world = services.Workspace.World
assert(world and world:GetAttribute("GroundReady") == true)
assert(
	not services.Players.CharacterAutoLoads and fixture.characterLoads() == 0,
	"Players spawned before dependent systems could start"
)
builder.startSpawning()
local data = worldModules.MapMesh:FindFirstChild("Data")
local expectMesh = not fixture.fallback and data and #data:GetChildren() > 0
if expectMesh then
	assert(world:GetAttribute("GroundMode") == "Mesh", world:GetAttribute("GroundFallbackReason"))
	assert(#writes == 0, "Mesh startup wrote Terrain")
	assert(world:GetAttribute("MapCollisionParts") > 0, "Polygon collision did not build")
else
	assert(world:GetAttribute("GroundMode") == "Terrain")
	local repairs = world:GetAttribute("TerrainRepairChunks")
	assert(repairs > 0, "Generated terrain never repaired the simulated raised surface")
	assert(#writes == world:GetAttribute("TerrainChunks") + repairs)
end
local baked, editable, requests = fixture.meshStats()
assert(baked == 0 and editable == 0 and requests == 0, "Server requested EditableMesh")
assert(services.Players.CharacterAutoLoads, "Automatic spawning was not restored")
assert(
	waitingPlayer.Character and fixture.characterLoads() == 1,
	"Waiting player did not spawn once"
)
load(worldModules.MapAudit).check(world)
local paving = load(worldModules.TerrainPaving)
local probe = paving.mapProbe(world)
if expectMesh then
	-- The lead sampled these plaza corners in Studio. Keep the bake's extra
	-- clearance here as well as the hard minimum checked across all paving.
	for _, top in
		{
			r.Vector3.new(0.9986, 0.21, 92.965),
			r.Vector3.new(37.03, 0.21, 91.96),
			r.Vector3.new(-96.96, 0.21, 77.21),
		}
	do
		local ground = assert(probe(top), `Missing plaza shoulder beneath {top}`)
		assert(top.Y - ground >= 0.3, `Plaza clearance margin lost at {top}: {top.Y - ground}`)
	end
end
local failures = {}
fixture.obstruct(r.Vector3.zero)
paving.checkFields(world, probe, failures)
assert(
	#failures == 1 and failures[1]:find("pale_field", 1, true),
	"Buried field escaped the clearance audit"
)
local candidates = {}
for _, surface in paving.collect(world) do
	local name = surface.part.Name
	if name == "Spawn Plaza" or name == "Curved Causeway" then
		candidates[name] = candidates[name] or surface
	end
end
for _, name in { "Spawn Plaza", "Curved Causeway" } do
	local surface = assert(candidates[name], name)
	fixture.obstruct(
		surface.box.frame.Position + surface.box.frame.UpVector * (surface.box.size.Y / 2)
	)
	table.clear(failures)
	paving.check({ surface }, probe, failures)
	assert(#failures == 1, "Buried " .. name .. " escaped the clearance audit")
end
