--!strict
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local EditableFixture = require("./EditableFixture")
local process = require("@lune/process")
local fallback = table.find(process.args, "fallback") ~= nil
local workspaceDefaults = r.Instance.new("Workspace")
local writes = {}
local materialColors = {}
local terrainYields = 0
local delays = {}
local lastWriteYield = -1
local terrainProbed = false
local terrainColumns = { {}, {}, {} }
local obstruction: Vector3? = nil
local selectRenderedTerrain = true
local tags = {}
local methods = {}
local mt = {}
local function new(className)
	return setmetatable({
		_mockProperties = {
			Name = className,
			ClassName = className,
			Enabled = true,
			Archivable = true,
			Transparency = 0,
			Position = r.Vector3.zero,
			CFrame = r.CFrame.identity,
			Shape = if className == "Part" then r.Enum.PartType.Block else nil,
			WorldPivot = r.CFrame.identity,
			Destroying = { Once = function() end },
		},
		children = {},
		attributes = {},
	}, mt)
end
local editables = EditableFixture.make(new, fallback)
for name, method in editables.assets do
	methods[name] = method
end
function mt.__index(self, key)
	if key == "Position" and self:IsA("BasePart") then
		return self._mockProperties.CFrame.Position
	end
	local property = self._mockProperties[key]
	return if property ~= nil then property else methods[key] or self:FindFirstChild(key)
end
function mt.__newindex(self, key, value)
	if key == "Parent" then
		if self.Parent then
			table.remove(self.Parent.children, table.find(self.Parent.children, self))
		end
		if value then
			table.insert(value.children, self)
		end
	end
	self._mockProperties[key] = value
end
function methods:IsA(className)
	local own = self.ClassName
	return own == className
		or (className == "BasePart" and table.find(
			{ "Part", "WedgePart", "SpawnLocation", "MeshPart", "UnionOperation" },
			own
		) ~= nil)
		or (className == "Light" and own:sub(-5) == "Light")
		or (className == "LuaSourceContainer" and own:sub(-6) == "Script")
end
function methods:GetChildren()
	return table.clone(self.children)
end
function methods:GetDescendants()
	local result = {}
	local function walk(parent)
		for _, child in parent.children do
			table.insert(result, child)
			walk(child)
		end
	end
	walk(self)
	return result
end
function methods:FindFirstChild(name)
	for _, child in self.children do
		if child.Name == name then
			return child
		end
	end
	return nil
end
function methods:FindFirstAncestor(name)
	local ancestor = self.Parent
	while ancestor do
		if ancestor.Name == name then
			return ancestor
		end
		ancestor = ancestor.Parent
	end
	return nil
end
function methods:IsDescendantOf(ancestor)
	local parent = self.Parent
	while parent do
		if parent == ancestor then
			return true
		end
		parent = parent.Parent
	end
	return false
end
function methods:FindFirstChildOfClass(class)
	for _, child in self.children do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end
function methods:SetAttribute(key, value)
	self.attributes[key] = value
end
function methods:GetAttribute(key)
	return self.attributes[key]
end
function methods:GetFullName()
	return if self.Parent then self.Parent:GetFullName() .. "." .. self.Name else self.Name
end
function methods:Destroy()
	self.Parent = nil
end
function methods:Clone()
	local copy = new(self.ClassName)
	for key, value in self._mockProperties do
		if key ~= "Parent" then
			copy[key] = value
		end
	end
	for key, value in self.attributes do
		copy:SetAttribute(key, value)
	end
	for _, child in self.children do
		child:Clone().Parent = copy
	end
	return copy
end
function methods:ScaleTo(scale)
	local pivot = self.WorldPivot
	for _, part in self:GetDescendants() do
		if part:IsA("BasePart") then
			local relative = pivot:ToObjectSpace(part.CFrame)
			part.Size *= scale
			part.CFrame = pivot * (relative.Rotation + relative.Position * scale)
		end
	end
end
function methods:PivotTo(frame)
	for _, part in self:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame = frame * part.CFrame
		end
	end
end
function methods:GetPivot()
	return self.WorldPivot
end
function methods:FillBlock() end
function methods:Fire() end
function methods:IsServer()
	return true
end
function methods:SetMaterialColor(material, color)
	assert(
		material ~= r.Enum.Material.Grass
			and material ~= r.Enum.Material.LeafyGrass
			and material ~= r.Enum.Material.Mud,
		"Fallback painted meadow terrain"
	)
	assert(color.B > color.G, "Fallback paint lost its indigo or blue undertone")
	materialColors[material] = color
end
function methods:WriteVoxels(region, resolution, materials, occupancy)
	assert(resolution == 4)
	local min, max =
		region.CFrame.Position - region.Size / 2, region.CFrame.Position + region.Size / 2
	assert(min.X % 4 == 0 and min.Y % 4 == 0 and min.Z % 4 == 0)
	assert(max.X % 4 == 0 and max.Y % 4 == 0 and max.Z % 4 == 0)
	assert(min.Y > workspaceDefaults.FallenPartsDestroyHeight)
	assert(terrainYields > lastWriteYield, "Terrain writes must yield between chunks")
	lastWriteYield = terrainYields
	local insideExistingChunk = false
	for _, prior in writes do
		if terrainProbed then
			insideExistingChunk = insideExistingChunk
				or (
					min.X >= prior.min.X
					and min.Z >= prior.min.Z
					and min.Y == prior.min.Y
					and max.X <= prior.max.X
					and max.Z <= prior.max.Z
					and max.Y == prior.max.Y
				)
		else
			assert(
				max.X <= prior.min.X
					or min.X >= prior.max.X
					or max.Y <= prior.min.Y
					or min.Y >= prior.max.Y
					or max.Z <= prior.min.Z
					or min.Z >= prior.max.Z,
				"Base terrain chunks overwrite each other"
			)
		end
	end
	assert(not terrainProbed or insideExistingChunk, "Repair wrote outside its original chunk")
	assert(#materials == region.Size.X / 4 and #occupancy == #materials)
	local floor = math.round((min.Y + 76) / 220) + 1
	local baseX, baseZ = min.X / 4, min.Z / 4
	for x, columns in occupancy do
		local ix = baseX + x - 1
		local row = terrainColumns[floor][ix] or {}
		terrainColumns[floor][ix] = row
		for z = 0, region.Size.Z / 4 - 1 do
			row[baseZ + z] = nil
		end
		assert(#columns == region.Size.Y / 4 and #materials[x] == #columns)
		for y, cells in columns do
			assert(#cells == region.Size.Z / 4 and #materials[x][y] == #cells)
			for z, fill in cells do
				assert(fill >= 0 and fill <= 1)
				local material = materials[x][y][z]
				assert(
					if fill > 0 then materialColors[material] else material == r.Enum.Material.Air
				)
				if fill > 0 then
					row[baseZ + z - 1] = min.Y + (y - 1 + fill) * 4
				end
			end
		end
	end
	table.insert(writes, { min = min, max = max, materials = materials, occupancy = occupancy })
end
function methods:Raycast(origin, delta, params)
	assert(params.FilterType == r.Enum.RaycastFilterType.Include and params.IgnoreWater)
	assert(#params.FilterDescendantsInstances == 1)
	local subject = params.FilterDescendantsInstances[1]
	if subject ~= self.Terrain then
		assert(subject.Name == "MapMesh", subject.Name)
		local point = origin - r.Vector3.yAxis * 32
		local y = editables.sample(subject, point)
		if obstruction and (point - obstruction).Magnitude < 6 then
			y = (y or obstruction.Y) + 5
		end
		if y and y <= origin.Y and y >= origin.Y + delta.Y then
			return { Instance = subject, Position = r.Vector3.new(origin.X, y, origin.Z) }
		end
		return nil
	end
	terrainProbed = true
	local floor = math.clamp(math.round((origin.Y - 32) / 220) + 1, 1, #terrainColumns)
	local columns = terrainColumns[floor]
	local x, z = (origin.X - 2) / 4, (origin.Z - 2) / 4
	local ix, iz = math.floor(x), math.floor(z)
	local a, b = columns[ix], columns[ix + 1]
	local nearest = if x - ix < 0.5 then a else b
	local y = nearest and nearest[math.round(z)]
	if a and b and a[iz] and a[iz + 1] and b[iz] and b[iz + 1] then
		local left = a[iz] + (a[iz + 1] - a[iz]) * (z - iz)
		local right = b[iz] + (b[iz + 1] - b[iz]) * (z - iz)
		y = left + (right - left) * (x - ix)
	end
	if not y then
		return nil
	end
	-- Emulate the raised collision surface seen in Studio, plus a local
	-- bump on the spawn walk to exercise the post-write correction.
	y += 2.25
	if floor == 1 and math.abs(origin.X) < 14 and math.abs(origin.Z - 79) < 12 then
		y += 0.55
	end
	if obstruction and (origin - r.Vector3.yAxis * 32 - obstruction).Magnitude < 6 then
		y += 5
	end
	if y <= origin.Y and y >= origin.Y + delta.Y then
		return { Instance = self.Terrain, Position = r.Vector3.new(origin.X, y, origin.Z) }
	end
	return nil
end
function methods:ReadVoxels(region, resolution)
	assert(resolution == 4)
	local min = region.CFrame.Position - region.Size / 2
	local materials, occupancy = {}, {}
	for x = 1, region.Size.X / 4 do
		local px = min.X + (x - 1) * 4
		materials[x], occupancy[x] = {}, {}
		for y = 1, region.Size.Y / 4 do
			local py = min.Y + (y - 1) * 4
			materials[x][y], occupancy[x][y] = {}, {}
			for z = 1, region.Size.Z / 4 do
				local pz = min.Z + (z - 1) * 4
				local material, fill = r.Enum.Material.Air, 0
				for index = #writes, 1, -1 do
					local write = writes[index]
					local a, b = write.min, write.max
					if
						px >= a.X
						and px < b.X
						and py >= a.Y
						and py < b.Y
						and pz >= a.Z
						and pz < b.Z
					then
						local ix, iy, iz =
							(px - a.X) / 4 + 1, (py - a.Y) / 4 + 1, (pz - a.Z) / 4 + 1
						material, fill = write.materials[ix][iy][iz], write.occupancy[ix][iy][iz]
						break
					end
				end
				materials[x][y][z], occupancy[x][y][z] = material, fill
			end
		end
	end
	return materials, occupancy
end
function methods:GetPlayers()
	return self:GetChildren()
end
function methods:IsStudio()
	return false
end
function methods:AddTag(instance, tag)
	tags[instance] = tags[instance] or {}
	tags[instance][tag] = true
end
function methods:RemoveTag(instance, tag)
	if tags[instance] then
		tags[instance][tag] = nil
	end
end
function methods:HasTag(instance, tag)
	return tags[instance] and tags[instance][tag] == true
end
local function child(parent, name, class)
	local item = new(class or "Folder")
	item.Name, item.Parent = name, parent
	return item
end
local function mockModel(source, parent)
	local item = child(parent, source.Name, source.ClassName)
	if source:IsA("BasePart") then
		for _, key in { "Size", "CFrame", "Material", "Color", "Shape", "Transparency" } do
			local ok, value = pcall(function()
				return source[key]
			end)
			if ok then
				item[key] = value
			end
		end
		item:SetAttribute("KitAccent", source:GetAttribute("KitAccent"))
		item:SetAttribute("KitEffect", source:GetAttribute("KitEffect"))
	end
	for _, sub in source:GetChildren() do
		mockModel(sub, item)
	end
	return item
end
local services = {}
for _, name in
	{
		"Workspace",
		"Lighting",
		"ServerStorage",
		"ReplicatedStorage",
		"ServerScriptService",
		"RunService",
		"CollectionService",
		"Players",
		"AssetService",
	}
do
	services[name] = new(name)
end
child(services.Workspace, "Terrain", "Terrain")
services.Workspace.FallenPartsDestroyHeight = workspaceDefaults.FallenPartsDestroyHeight
services.Players.CharacterAutoLoads = true
local waitingPlayer = child(services.Players, "WaitingPlayer", "Player")
local characterLoads = 0
function waitingPlayer:LoadCharacterAsync()
	assert(services.Workspace.World:GetAttribute("GroundReady") == true)
	characterLoads += 1
	self.Character = new("Model")
end
local kit = child(services.ServerStorage, "Models")
if not fallback then
	for _, filename in fs.readDir("models") do
		if filename:sub(-5) == ".rbxm" then
			for _, source in r.deserializeModel(fs.readFile("models/" .. filename)) do
				mockModel(source, kit)
			end
		end
	end
end
local server = child(services.ServerScriptService, "Server")
local worldModules = child(server, "World")
local systems = child(server, "Systems")
local shared = child(services.ReplicatedStorage, "Shared")
local function readModules(path, parent)
	for _, file in fs.readDir(path) do
		local asset = path .. "/" .. file
		if fs.isDir(asset) then
			local entry = asset .. "/init.luau"
			local folder =
				child(parent, file, if fs.isFile(entry) then "ModuleScript" else "Folder")
			if fs.isFile(entry) then
				folder.path = entry
			end
			readModules(asset, folder)
		elseif file:sub(-5) == ".luau" and file ~= "init.luau" then
			local module = child(parent, file:sub(1, -6), "ModuleScript")
			module.path = asset
		end
	end
end
readModules("src/server/World", worldModules)
readModules("src/server/Systems", systems)
readModules("src/server/Mesh", child(server, "Mesh"))
readModules("src/shared", shared)
for _, arg in process.args do
	local path = arg:match("^%-%-mesh%-data=(.+)$")
	if path then
		local prior = worldModules.MapMesh:FindFirstChild("Data")
		if prior then
			prior:Destroy()
		end
		readModules(path, child(worldModules.MapMesh, "Data"))
	end
end
local config = shared.Config
if fallback then
	local polygon = worldModules.MapMesh:FindFirstChild("Data")
	if polygon then
		polygon:Destroy()
	end
	local decor = worldModules.Decor
	if decor then
		decor:Destroy()
	end
end
local modules = {}
local function load(module)
	assert(module, "unknown module")
	if module == config then
		return {
			Zones = load(config.Zones),
			RuneAltars = load(config.RuneAltars),
			Space = load(config.Space),
		}
	end
	if modules[module] == nil then
		local fn = assert(loadstring(fs.readFile(module.path), "=" .. module.path))
		local env = setmetatable({
			script = module,
			require = load,
			Instance = { new = new },
			Content = {
				fromObject = function(object)
					return object
				end,
			},
			Enum = setmetatable({ CreateContentResult = { Success = "Success" } }, {
				__index = function(_, key)
					return r.Enum[key]
				end,
			}),
			RaycastParams = {
				new = function()
					return {}
				end,
			},
			task = {
				wait = function(seconds)
					assert(services.Workspace.World == nil, "World published during terrain writes")
					assert(
						not services.Players.CharacterAutoLoads,
						"Spawning enabled during terrain writes"
					)
					terrainYields += 1
					if seconds then
						table.insert(delays, seconds)
					end
				end,
				spawn = function(callback)
					callback()
				end,
				defer = function(callback)
					callback()
				end,
			},
			game = {
				GetService = function(_, name)
					return assert(services[name], name)
				end,
			},
			Random = {
				new = function(seed)
					local state = seed
					local function advance()
						state = (state * 16807) % 2147483647
						return state / 2147483647
					end
					return {
						NextNumber = function(_, from, to)
							local low, high = from or 0, to or 1
							return low + (high - low) * advance()
						end,
						NextInteger = function(_, from, to)
							return from + math.floor((to - from + 1) * advance())
						end,
					}
				end,
			},
		}, {
			__index = function(_, key)
				return r[key] or getfenv()[key]
			end,
		})
		setfenv(fn, env)
		modules[module] = fn() or false
		if module == worldModules.Layout and selectRenderedTerrain then
			-- Decor uses the baked Terrain surface in Studio. Supply the fixture's
			-- equivalent because its mock Terrain is a Luau table.
			local support
			modules[module].decorHeightAt = function(point)
				support = support or load(worldModules.TerrainPaving).probe()
				return support(point)
			end
		end
	end
	return modules[module]
end
return {
	services = services,
	systems = systems,
	worldModules = worldModules,
	load = load,
	writes = writes,
	characterLoads = function()
		return characterLoads
	end,
	waitingPlayer = waitingPlayer,
	fallback = fallback,
	meshStats = editables.stats,
	failMeshesAfter = editables.failAfter,
	denyEditable = editables.deny,
	meshDelays = delays,
	setMapChunks = function(chunks, collision)
		local map = worldModules.MapMesh
		for _, name in { "Data", "Collision" } do
			local prior = map:FindFirstChild(name)
			if prior then
				prior:Destroy()
			end
		end
		local data = child(map, "Data")
		for name, definition in chunks do
			modules[child(data, name, "ModuleScript")] = definition
		end
		if collision then
			local tiles = child(map, "Collision")
			for name, definition in collision do
				modules[child(tiles, name, "ModuleScript")] = definition
			end
		end
	end,
	obstruct = function(position)
		obstruction = position
	end,
	useAuthoredHeights = function()
		selectRenderedTerrain = false
	end,
}
