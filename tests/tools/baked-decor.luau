--!strict
local fixture = require("./WorldFixture")

local shared = fixture.services.ReplicatedStorage.Shared
local tags = fixture.services.CollectionService
local packedData = shared.Mesh.WorldData
local createCalls = 0
function fixture.services.AssetService:CreateEditableMesh()
	createCalls += 1
	error("A server tried building an EditableMesh")
end

local builder = fixture.load(fixture.systems.WorldBuilder)
builder.init()
builder.start()
builder.startSpawning()
local world = fixture.services.Workspace.World
local decor = assert(world:FindFirstChild("Decor"))
assert(world:GetAttribute("GroundMode") == "Mesh", world:GetAttribute("GroundFallbackReason"))
assert(decor:GetAttribute("DistrictLandmarks") >= 14, "A district lost its landmark")
local parts, treeCount, boards, plinths, map, visuals, colliders, mapFallback, liftBeams =
	0, 0, 0, 0, 0, 0, 0, 0, 0

for _, item in world:GetDescendants() do
	if item:IsA("BasePart") then
		parts += 1
	end
	local key = item:GetAttribute("BakedMesh")
	if key then
		visuals += 1
		assert(item:IsA("Part") and item.Anchored and item.Transparency == 1)
		assert(not item.CanTouch and not item.CastShadow and tags:HasTag(item, "BakedMeshVisual"))
		assert(item.CFrame and item.Size.X > 0 and item.Size.Y > 0 and item.Size.Z > 0)
		local visualTransparency = item:GetAttribute("BakedTransparency")
		assert(item.Color and item.Material)
		assert(
			type(visualTransparency) == "number"
				and visualTransparency >= 0
				and visualTransparency <= 1
		)
		assert(type(item:GetAttribute("BakedDoubleSided")) == "boolean")
		local group, module = key:match("^([%w_]+)/([%w_]+)$")
		assert(group and module and packedData[group]:FindFirstChild(module), key)
		if group == "map" then
			map += 1
			assert(item:GetAttribute("Floor") and not item.CanCollide and not item.CanQuery)
		elseif key == "props12/lift_column_beam" and item.Name == "Lift Column" then
			liftBeams += 1
			assert(visualTransparency == 0.89, "Lift beam lost its authored transparency")
		elseif item.Name == "Stationary Footing" then
			plinths += 1
			assert(not item:FindFirstAncestor("BoardFrame"))
		end
	elseif tags:HasTag(item, "BakedMapFallback") then
		mapFallback += 1
		assert(
			item:IsA("BasePart")
				and item.CanCollide
				and item.Transparency == 1
				and item:GetAttribute("Floor")
		)
	elseif item.Name == "Decor Collider" then
		colliders += 1
		assert(item:IsA("Part") and item.Anchored and item.CanCollide and item.Transparency == 1)
	end
	if item:GetAttribute("DecorTree") then
		treeCount += 1
		local root = assert(item:FindFirstChild("Rooted Trunk"))
		local crown = assert(item:FindFirstChild("Branching Crown and Roots"))
		local pendant = assert(item:FindFirstChild("Pendant Lantern"))
		assert(item:GetAttribute("BlenderTree") and crown:GetAttribute("BakedMesh"))
		assert(root:IsA("Part") and root.Transparency == 1 and root.CanCollide)
		assert(root:GetAttribute("SwirlColor") or root:GetAttribute("DecorFallbackSwirl"))
		assert(pendant:GetAttribute("BakedMesh") == "trees/pendant")
	elseif item.Name == "BoardFrame" and item:IsA("Model") then
		boards += 1
		local crest = assert(item:FindFirstChild("District Crest"))
		assert(crest:GetAttribute("BakedMesh") == "propkit/board_crest")
		assert(crest:FindFirstChild("District Emblem") and item:FindFirstChild("Neon Crest Inlay"))
		local face = item.Parent
		for _, shape in item:GetChildren() do
			if shape.Name == "Carved Side Wing" then
				local at = face.CFrame:PointToObjectSpace(shape.CFrame.Position)
				assert(
					math.abs(at.X) - shape.Size.X / 2 >= face.Size.X / 2 - 0.04,
					"Wing overlaps board face"
				)
			end
		end
	end
end

local baked, editable = fixture.meshStats()
assert(
	createCalls == 0 and baked == 0 and editable == 0,
	"The server entered EditableMesh creation"
)
assert(parts <= 9000 and map == 19 and mapFallback > 0 and colliders >= 28)
assert(treeCount >= 60 and boards >= 48 and plinths == boards)
if packedData:FindFirstChild("props12") then
	assert(liftBeams == 4, "Missing a baked lift column on a floor")
end
print(
	string.format(
		"Server mesh placement: %d parts, %d tagged visuals, %d trees, %d frames, %d map pieces, zero server bakes",
		parts,
		visuals,
		treeCount,
		boards,
		map
	)
)
