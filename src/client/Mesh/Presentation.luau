--!strict

local CollectionService = game:GetService("CollectionService")
local EncodingService = game:GetService("EncodingService")
local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local BakedMesh = require(Mesh.BakedMesh)
local PackedMesh = require(Mesh.PackedMesh)

local Presentation = {}
local white = Color3.new(1, 1, 1)

function Presentation.load(key: string): MeshPart?
	local folderName, moduleName = key:match("^([%w_]+)/([%w_]+)$")
	local folder = folderName and Mesh.WorldData:FindFirstChild(folderName)
	local module = if folder and moduleName then folder:FindFirstChild(moduleName) else nil
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, part = pcall(function(): MeshPart?
		local loaded, encoded = pcall(require, module)
		assert(loaded and typeof(encoded) == "string", "Missing packed visual data")
		local zipped = EncodingService:Base64Decode(buffer.fromstring(encoded))
		local compression = Enum.CompressionAlgorithm.Zstd
		local length = EncodingService:GetDecompressedBufferSize(zipped, compression)
		assert(
			length and length >= 20 and length <= 256 * 1024,
			"Invalid world mesh expansion size"
		)
		local bytes = EncodingService:DecompressBuffer(zipped, compression)
		local data = PackedMesh.decode(bytes)
		local options: BakedMesh.Props = {
			name = key,
			priority = if folderName == "map" then "map" else "decor",
			canCollide = false,
		}
		local template = BakedMesh.part(data, options)
		BakedMesh.release(data)
		return template
	end)
	if ok then
		return part
	end
	warn(string.format("Couldn't hydrate %s (%s)", key, tostring(part)))
	return nil
end

local function mount(
	visual: BasePart,
	anchor: BasePart,
	parent: Instance,
	size: Vector3,
	frame: CFrame
)
	visual.Size, visual.CFrame = size, frame
	visual.Anchored, visual.Massless = false, true
	visual.CanCollide, visual.CanQuery, visual.CanTouch = false, false, false
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = anchor, visual
	weld.Parent = visual
	visual.Parent = parent
end

local function primitive(anchor: BasePart, key: string, color: Color3): (Part, Vector3, CFrame)
	local visual = Instance.new("Part")
	local size, frame = anchor.Size, anchor.CFrame
	if key:sub(1, 6) == "trees/" and key ~= "trees/pendant" then
		visual.Shape = Enum.PartType.Ball
		local ground = anchor.Parent
		local trunk = ground and ground:FindFirstChild("Rooted Trunk")
		if trunk and trunk:IsA("BasePart") then
			local stem = Instance.new("Part")
			stem.Color, stem.Material = trunk.Color, Enum.Material.Wood
			mount(stem, trunk, visual, trunk.Size, trunk.CFrame)
		end
		return visual,
			Vector3.new(size.X, size.Y * 0.55, size.Z),
			frame * CFrame.new(0, size.Y * 0.225, 0)
	end
	if key == "trees/pendant" then
		visual.Shape = Enum.PartType.Ball
	elseif key == "propkit/arch_gate" or key == "propkit/torii" or key == "propkit/ruin" then
		for _, side in { -1, 1 } do
			local post = Instance.new("Part")
			post.Color, post.Material = color, anchor.Material
			mount(
				post,
				anchor,
				visual,
				Vector3.new(size.X * 0.08, size.Y * 0.95, size.Z * 0.7),
				frame * CFrame.new(side * size.X * 0.37, -size.Y * 0.025, 0)
			)
		end
		return visual,
			Vector3.new(size.X, size.Y * 0.09, size.Z * 0.65),
			frame * CFrame.new(0, size.Y * 0.39, 0)
	end
	return visual, size, frame
end

function Presentation.attach(
	anchor: BasePart,
	key: string,
	template: MeshPart?
): (BasePart, RBXScriptConnection?)
	local fallback = anchor:GetAttribute("BakedFallbackColor")
	local color = if not template and typeof(fallback) == "Color3" then fallback else anchor.Color
	local part: BasePart, size: Vector3, frame: CFrame
	if template then
		local mesh = template:Clone()
		mesh.DoubleSided = anchor:GetAttribute("BakedDoubleSided") == true
		part, size, frame = mesh, anchor.Size, anchor.CFrame
	else
		part, size, frame = primitive(anchor, key, color)
	end
	local opacity = anchor:GetAttribute("BakedTransparency")
	part.Name = "Local Baked Visual"
	part.Color, part.Material = color, anchor.Material
	part.Transparency = if type(opacity) == "number" then opacity else 0
	part.CastShadow = template ~= nil and anchor:GetAttribute("BakedCastShadow") == true
	mount(part, anchor, anchor, size, frame)
	local followColor: RBXScriptConnection? = nil
	if CollectionService:HasTag(anchor, "FxLantern") then
		followColor = anchor:GetPropertyChangedSignal("Color"):Connect(function()
			part.Color = anchor.Color:Lerp(white, 0.04)
		end)
	end
	return part, followColor
end

return Presentation
