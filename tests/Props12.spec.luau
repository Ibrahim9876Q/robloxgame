--!strict
-- Run from the repo root with lune run tests/Props12.spec.luau.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local fixture = require("./tools/WorldFixture")
local Format = require("../src/shared/Mesh/MeshFormat")
local bounds = require("../src/shared/Mesh/WorldMeshBounds")

local CFrame, Vector2, Vector3 = roblox.CFrame, roblox.Vector2, roblox.Vector3
local load = fixture.load
local modules = fixture.worldModules
local Build = load(modules.Build)
local Props = load(modules.Props)
local hub = Build.folder(fixture.services.Workspace, "Prop Verification")
local ground = Build.folder(hub, "Geometry")
local ctx = {
	lifts = Build.folder(hub, "Lifts"),
	boards = Build.folder(hub, "Boards"),
	infoBoards = Build.folder(hub, "InfoBoards"),
	runeAltars = Build.folder(hub, "RuneAltars"),
	pads = Build.folder(hub, "Pads"),
	fields = Build.folder(hub, "Fields"),
}

local source = "assets/vfx-src/props12/mesh-data/"
local packed = "src/shared/Mesh/WorldData/props12/"
local bakeCount = 0
for _, file in fs.readDir(source) do
	local name = assert(file:match("^([%w_]+)%.luau$"))
	local data = assert(loadstring(fs.readFile(source .. file)))()
	local payload = assert(loadstring(fs.readFile(packed .. file)))()
	local low, high = Format.bounds(data)
	local placement = assert(bounds["props12/" .. name])
	assert(type(payload) == "string" and #payload > 20)
	assert(#data.indices / 3 <= 1500)
	for axis = 1, 3 do
		assert(math.abs(placement[axis] - (low[axis] + high[axis]) / 2) < 1e-5, name)
		assert(math.abs(placement[axis + 3] - (high[axis] - low[axis])) < 1e-5, name)
	end
	bakeCount += 1
end
assert(bakeCount >= 82, "Missing props12 geometry")

local base = Vector3.new(25, 8, 45)
Props.arrivalSeal(ground, base, Build.white)
Props.lantern(ground, base + Vector3.xAxis * 7, Build.white, true)
local seal = assert(ground:FindFirstChild("Arrival Seal"))
assert(seal:GetAttribute("BakedMesh") == "props12/arrival_seal")
assert(seal:GetAttribute("BakedFallbackShape") == "RingY")
assert((seal.CFrame * seal.PivotOffset).Position == base)
local lantern = assert(ground:FindFirstChild("Lantern"))
local glass = assert(lantern:FindFirstChild("Lantern Glass"))
assert(glass:FindFirstChildOfClass("PointLight"))
assert(fixture.services.CollectionService:HasTag(glass, "FxLantern"))

local floorGeometry = { Build.folder(ground, "Floor1"), Build.folder(ground, "Floor2") }
load(modules.FloorPlazas).lift(ctx, floorGeometry, 1, 0, 0)
assert(#ctx.lifts:GetChildren() == 2)
for index, parent in floorGeometry do
	local terminal = assert(parent:FindFirstChild("Lift Terminal"))
	local ring = assert(terminal:FindFirstChild("Lift Portal Ring"))
	assert(ring:GetAttribute("BakedFallbackShape") == "RingZ")
	local approach = assert(terminal:FindFirstChild("Lift Approach"))
	assert(approach.Size == Vector3.new(14, 1.35, 12) and approach.CanCollide)
	assert(approach:GetAttribute("MapWalkway") == true)
	local guard = assert(terminal:FindFirstChild("Shaft Back Guard"))
	assert(guard.CanCollide and guard.Transparency == 1)
	assert(guard:GetAttribute("BakedFallbackVisibleTransparency") == 0)
	assert(ctx.lifts:FindFirstChild("Floor" .. index .. "To" .. (3 - index)))
end

local shrine = Build.model(ground, "Rune Sanctuary", roblox.Enum.ModelStreamingMode.Atomic)
load(modules.RuneSanctum).altar(
	ctx,
	{ geometry = shrine, frame = CFrame.new(base), stone = Build.slate },
	"starter",
	Vector2.new(-26, -8),
	Vector2.new(-26, 22)
)
local altar = assert(shrine:GetChildren()[1])
local crystal = assert(altar:FindFirstChild("Suspended Rune Crystal"))
assert(crystal:GetAttribute("KitEffect") == "Crystal")
local court = assert(altar:FindFirstChild("Altar Court"))
assert(court.CanCollide and court.Transparency == 1)
assert(ctx.runeAltars:FindFirstChild("starter"):GetAttribute("Radius") == 9)

local landmarks = {
	{ "StarfallIsle", "Galaxy Dais", "galaxy_dais", 0.22, 22 },
	{ "ConstellationPeak", "Star Map Floor", "star_map", 0.19, 34.25 },
	{ "SolarArray", "Collector Court", "collector_court", 0.02, 34 },
	{ "VoidSingularity", "Singularity Platform", "void_platform", 0.25, 31 },
}
local level = Vector3.new(125, 220, -50)
for _, landmark in landmarks do
	local scenario = Build.model(ground, landmark[1], roblox.Enum.ModelStreamingMode.Atomic)
	load(modules[landmark[1]]).build(ctx, hub, {
		geometry = scenario,
		frame = CFrame.new(level) * CFrame.Angles(0, 0.76, 0),
		stone = Build.slate,
		accent = Build.white,
	})
	local collider = assert(scenario:FindFirstChild(landmark[2]))
	local mesh = assert(scenario:FindFirstChild("Baked " .. landmark[3]))
	assert(collider.CanCollide and collider.CanQuery and collider.Transparency == 1)
	assert(collider.Size.Y == landmark[5] * 2 and collider.Size.Z == landmark[5] * 2)
	assert(math.abs(collider.Position.Y + collider.Size.X / 2 - (level.Y + landmark[4])) < 1e-4)
	assert(math.abs((mesh.CFrame * mesh.PivotOffset).Y - (level.Y + landmark[4])) < 1e-4)
	assert(mesh:GetAttribute("BakedMesh") == "props12/" .. landmark[3])
	assert(mesh:GetAttribute("BakedFallbackShape") == "None")
	assert(collider:GetAttribute("BakedFallbackGroup") == mesh:GetAttribute("BakedFallbackGroup"))
	assert(collider:GetAttribute("BakedFallbackVisibleTransparency") == 0)
end

for _, item in hub:GetDescendants() do
	if type(item:GetAttribute("BakedMesh")) == "string" then
		assert(item.Transparency == 1 and not item.CanCollide and not item.CanQuery)
	end
end
print(
	string.format(
		"Phase 12 props: %d Blender layers, invisible landmark colliders, original walking planes and failure fallbacks passed",
		bakeCount
	)
)
