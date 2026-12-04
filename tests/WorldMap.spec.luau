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

local function checkEssenceField(name: string, expectedY: number)
	local field = assert(world.Fields:FindFirstChild(name), "Missing " .. name .. " anchor")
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
	assert(
		foundation and foundation.CanQuery and foundation.CanCollide,
		name .. " has no floor part"
	)
	assert(foundation.CFrame.UpVector.Y > 0.9999 and math.abs(fieldTop.Y - expectedY) < 0.001)
	assert(foundation.Size.X >= field.Size.X and foundation.Size.Z >= field.Size.Z)
	assert(foundation.Transparency == 1 and not foundation:GetAttribute("BakedFallbackGroup"))
	local apron = assert(foundation.Parent:FindFirstChild("Field Apron"))
	assert(apron.Transparency == 1 and apron.CanCollide, name .. " apron lost its hidden collision")
	assert(
		not apron:GetAttribute("BakedFallbackGroup"),
		name .. " apron registered a fallback block"
	)
	local tiles, curbs = 0, 0
	for _, part in foundation.Parent:GetChildren() do
		if part.Name == "Honed Plot Tile" and part:IsA("BasePart") then
			local top = part.CFrame * (r.Vector3.yAxis * (part.Size.Y / 2))
			assert(
				part.CanQuery
					and not part.CanCollide
					and part.Transparency == 1
					and part.CFrame.UpVector.Y > 0.9999
					and math.abs(top.Y - expectedY - 0.045) < 0.001,
				name .. " tile lost its query surface"
			)
			tiles += 1
		elseif part.Name == "Basalt Curb" and part:IsA("BasePart") then
			assert(
				not part.CanQuery and not part.CanCollide and part.Transparency == 1,
				name .. " curb must remain an invisible spawn boundary"
			)
			curbs += 1
		end
	end
	assert(tiles == 32 and curbs == 8, name .. " lost its spawn geometry")
	local art =
		assert(foundation.Parent:FindFirstChild("Baked " .. name), "Missing Blender " .. name)
	assert(
		art:GetAttribute("BakedMesh") == "paths12/" .. name
			and art:GetAttribute("BakedFloorWide") == true
			and art.Transparency == 1
			and not art.CanCollide
			and not art.CanQuery
	)
	assert(((art.CFrame * art.PivotOffset).Position - fieldTop).Magnitude < 0.001)
end

checkEssenceField("pale_field", 0.18)
checkEssenceField("twilight_field", 213.18)
checkEssenceField("astral_field", 448.18)

for floor, count in { 1, 3, 3 } do
	local geometry = assert(world.Geometry:FindFirstChild("Floor" .. floor))
	local art = assert(geometry:FindFirstChild("Baked Path Ribbons"))
	local prefix = "floor" .. floor .. "_paths"
	assert(#art:GetChildren() == count, prefix .. " is missing baked geometry")
	for chunk = 1, count do
		local key = string.format("%s%02d", prefix, chunk)
		local anchor = assert(art:FindFirstChild("Baked " .. key), key)
		assert(anchor:GetAttribute("BakedMesh") == "paths12/" .. key)
		assert(anchor:GetAttribute("BakedFloorWide") == true and anchor.Transparency == 1)
		assert(not anchor.CanCollide and not anchor.CanQuery)
		assert(not anchor:GetAttribute("BakedFallbackGroup"))
	end
	local colliders = 0
	for _, part in geometry:GetDescendants() do
		if part:GetAttribute("MapPathCollider") == true then
			assert(part.CanCollide and part.CanQuery and part.Transparency == 1)
			assert(part:GetAttribute("MapSurfaceCollider") == true)
			assert(not part:GetAttribute("BakedFallbackGroup"))
			colliders += 1
		end
	end
	assert(colliders > 0, prefix .. " is missing path collisions")

	local landscape = assert(geometry:FindFirstChild("Landscape Features"))
	local water = assert(landscape:FindFirstChild("Basin Water"))
	local waterArt = assert(landscape:FindFirstChild("Baked basin_water"), "Missing Blender basin")
	assert(water:GetAttribute("MapWater") == true and water.Transparency == 1)
	assert(
		not water.CanCollide
			and not water.CanQuery
			and not waterArt.CanCollide
			and not waterArt.CanQuery
	)
	assert(waterArt:GetAttribute("BakedMesh") == "paths12/basin_water")
	local waterTop = water.Position + r.Vector3.yAxis * (water.Size.X / 2)
	assert(((waterArt.CFrame * waterArt.PivotOffset).Position - waterTop).Magnitude < 0.001)
end

local deckKeys = {
	["Spawn Plaza"] = "spawn_plaza",
	["Lift Approach"] = "lift_approach",
	["Court Floor"] = "court",
	["Starfall Paving"] = "star_field",
	["Drift Basin"] = "nebula_field",
	["Drift Basin Approach"] = "basin_approach",
}
local deckCounts = {}
for _, part in world.Geometry:GetDescendants() do
	local key = deckKeys[part.Name]
	if part.Name == "Arrival Plaza Foundation" then
		key = "arrival_plaza_" .. (math.round(part.Position.Y / 220) + 1)
	end
	if not key or not part:IsA("BasePart") then
		continue
	end
	local name = part:GetFullName()
	assert(part.Transparency == 1 and part.CanCollide and part.CanQuery, name)
	assert(not part:GetAttribute("BakedFallbackGroup"), name .. " registered a fallback block")
	local top = part.CFrame * r.CFrame.new(0, part.Size.Y / 2, 0)
	local matched = false
	for _, art in part.Parent:GetChildren() do
		if art:GetAttribute("BakedMesh") == "paths12/" .. key then
			local pivot = art.CFrame * art.PivotOffset
			if (pivot.Position - top.Position).Magnitude < 0.001 then
				assert(pivot.LookVector:Dot(top.LookVector) > 0.9999, name)
				assert(
					art:GetAttribute("BakedFloorWide") == true
						and not art.CanCollide
						and not art.CanQuery,
					name
				)
				matched = true
				break
			end
		end
	end
	assert(matched, name .. " has no correctly placed Blender visual")
	deckCounts[key] = (deckCounts[key] or 0) + 1
end
assert(deckCounts.court == 7 and deckCounts.lift_approach == 4, "A court or lift lost its slab")
assert(
	deckCounts.arrival_plaza_2 == 1 and deckCounts.arrival_plaza_3 == 1,
	"An upper plaza is missing"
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
