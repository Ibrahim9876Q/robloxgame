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

local field = assert(world.Fields:FindFirstChild("pale_field"), "Missing pale_field anchor")
local fieldTop = field.CFrame * (r.Vector3.yAxis * (field.Size.Y / 2))
local foundation
for _, part in world.Geometry:GetDescendants() do
	if part:IsA("BasePart") and part.Name == "Field Foundation" then
		local top = part.CFrame * (r.Vector3.yAxis * (part.Size.Y / 2))
		if (top - fieldTop).Magnitude < 0.001 then
			foundation = part
			break
		end
	end
end
assert(foundation and foundation.CanQuery and foundation.CanCollide, "pale_field has no floor part")
assert(foundation.CFrame.UpVector.Y > 0.9999 and math.abs(fieldTop.Y - 0.18) < 0.001)
assert(foundation.Size.X >= field.Size.X and foundation.Size.Z >= field.Size.Z)
local tiles, curbs = 0, 0
for _, part in foundation.Parent:GetChildren() do
	if part.Name == "Honed Plot Tile" and part:IsA("BasePart") then
		local top = part.CFrame * (r.Vector3.yAxis * (part.Size.Y / 2))
		assert(
			part.CanQuery and math.abs(top.Y - 0.225) < 0.001,
			"pale_field tile lost its query surface"
		)
		tiles += 1
	elseif part.Name == "Basalt Curb" and part:IsA("BasePart") then
		assert(not part.CanQuery, "pale_field curb can intercept the Essence ray")
		curbs += 1
	end
end
assert(tiles > 0 and curbs == 8, "pale_field lost its spawn geometry")
local bakedField =
	assert(foundation.Parent:FindFirstChild("Baked pale_field"), "Missing Blender field")
assert(
	bakedField:GetAttribute("BakedMesh") == "paths12/pale_field"
		and bakedField.Transparency == 1
		and not bakedField.CanCollide
		and not bakedField.CanQuery
)
assert(((bakedField.CFrame * bakedField.PivotOffset).Position - fieldTop).Magnitude < 0.001)

for floor, count in { 1, 3, 3 } do
	local geometry = assert(world.Geometry:FindFirstChild("Floor" .. floor))
	local art = assert(geometry:FindFirstChild("Baked Path Ribbons"))
	local group = "floor" .. floor .. "_paths"
	assert(#art:GetChildren() == count, group .. " is missing baked geometry")
	for _, anchor in art:GetChildren() do
		assert(anchor:GetAttribute("BakedFallbackGroup") == group)
		assert(anchor:GetAttribute("BakedFloorWide") == true and anchor.Transparency == 1)
		assert(not anchor.CanCollide and not anchor.CanQuery)
	end
	local colliders = 0
	for _, part in geometry:GetDescendants() do
		if part:GetAttribute("MapPathCollider") == true then
			assert(part.CanCollide and part.CanQuery and part.Transparency == 1)
			assert(part:GetAttribute("BakedFallbackGroup") == group)
			assert(part:GetAttribute("BakedFallbackVisibleTransparency") == 0)
			colliders += 1
		end
	end
	assert(colliders > 0, group .. " is missing path collisions")
end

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
