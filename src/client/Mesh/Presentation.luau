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
	visual.Anchored, visual.Massless = true, true
	visual.CanCollide, visual.CanQuery, visual.CanTouch = false, false, false
	visual.Parent = parent
	local weld = Instance.new("Weld")
	weld.C0 = anchor.CFrame:ToObjectSpace(frame)
	weld.Part0, weld.Part1 = anchor, visual
	weld.Parent = visual
	visual.Anchored = false
end

local function ring(
	anchor: BasePart,
	proxy: Part,
	shape: string,
	color: Color3,
	transparency: number
)
	local frame, size = anchor.CFrame, anchor.Size
	local horizontal = shape == "RingY"
	local span = if horizontal then size.Z else size.Y
	local depth = if horizontal then size.Y else size.Z
	local width = math.min(size.X, span) * 0.09
	local up = if horizontal then frame.UpVector else -frame.LookVector
	local function point(angle: number): Vector3
		local x = math.cos(angle) * (size.X - width) / 2
		local y = math.sin(angle) * (span - width) / 2
		return frame:PointToWorldSpace(
			if horizontal then Vector3.new(x, 0, y) else Vector3.new(x, y, 0)
		)
	end
	local from = point(0)
	for index = 1, 8 do
		local to = point(index * math.pi / 4)
		local rail = Instance.new("Part")
		rail.Name = "Ring Fallback Segment"
		rail.Color, rail.Material, rail.Transparency = color, anchor.Material, transparency
		mount(
			rail,
			anchor,
			proxy,
			Vector3.new(width, depth, (to - from).Magnitude + width * 0.45),
			CFrame.lookAt(from:Lerp(to, 0.5), to, up)
		)
		from = to
	end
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
): (BasePart?, RBXScriptConnection?)
	local shape = anchor:GetAttribute("BakedFallbackShape")
	if not template and shape == "None" then
		return nil, nil
	end
	local fallback = anchor:GetAttribute("BakedFallbackColor")
	local color = if not template and typeof(fallback) == "Color3" then fallback else anchor.Color
	local opacity = anchor:GetAttribute("BakedTransparency")
	local transparency = if type(opacity) == "number" then opacity else 0
	local openRing = not template and (shape == "RingY" or shape == "RingZ")
	local part: BasePart, size: Vector3, frame: CFrame
	if template then
		local mesh = template:Clone()
		mesh.DoubleSided = anchor:GetAttribute("BakedDoubleSided") == true
		part, size, frame = mesh, anchor.Size, anchor.CFrame
	elseif shape == "RingY" or shape == "RingZ" then
		local proxy = Instance.new("Part")
		ring(anchor, proxy, shape, color, transparency)
		part, size, frame = proxy, anchor.Size, anchor.CFrame
	elseif shape == "CylinderY" then
		local cylinder = Instance.new("Part")
		cylinder.Shape = Enum.PartType.Cylinder
		local bounds = anchor.Size
		part, size, frame =
			cylinder,
			Vector3.new(bounds.Y, bounds.X, bounds.Z),
			anchor.CFrame * CFrame.Angles(0, 0, math.pi / 2)
	else
		part, size, frame = primitive(anchor, key, color)
	end
	part.Name = "Local Baked Visual"
	part.Color, part.Material = color, anchor.Material
	part.Transparency = if openRing then 1 else transparency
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
