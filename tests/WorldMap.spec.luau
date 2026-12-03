--!strict
-- Run from repo root with lune run tests/WorldMap.spec.luau [fallback].
local fs = require("@lune/fs")
local process = require("@lune/process")
local r = require("@lune/roblox")
local fallback = process.args[1] == "fallback"
local tags = {}
local methods = {}
local mt = {}
local function new(className)
	return setmetatable({
		props = {
			Name = className,
			ClassName = className,
			Enabled = true,
			Archivable = true,
			Transparency = 0,
			Position = r.Vector3.zero,
			CFrame = r.CFrame.identity,
		},
		children = {},
		attributes = {},
	}, mt)
end
function mt.__index(self, key)
	if key == "Position" and self:IsA("BasePart") then
		return self.props.CFrame.Position
	end
	return methods[key] or self.props[key] or self:FindFirstChild(key)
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
	self.props[key] = value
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
	for key, value in self.props do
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
	for _, part in self:GetDescendants() do
		if part:IsA("BasePart") then
			part.Size *= scale
			part.CFrame = part.CFrame.Rotation + part.Position * scale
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
function methods:FillBlock() end
function methods:IsStudio()
	return false
end
function methods:AddTag(instance, tag)
	tags[instance] = tag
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
	}
do
	services[name] = new(name)
end
child(services.Workspace, "Terrain", "Terrain")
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
local config = child(shared, "Config", "ModuleScript")
local function readModules(path, parent)
	for _, file in fs.readDir(path) do
		if file:sub(-5) == ".luau" then
			local module = child(parent, file:sub(1, -6), "ModuleScript")
			module.path = path .. "/" .. file
		end
	end
end
readModules("src/server/World", worldModules)
readModules("src/server/Systems", systems)
readModules("src/shared", shared)
readModules("src/shared/Config", config)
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
			game = {
				GetService = function(_, name)
					return assert(services[name], name)
				end,
			},
			Random = {
				new = function(seed)
					local state = seed
					return {
						NextNumber = function(_, from, to)
							state = (state * 16807) % 2147483647
							return from + (to - from) * state / 2147483647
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
	end
	return modules[module]
end
local builder = load(systems.WorldBuilder)
builder.init()
local world = services.Workspace.World
load(worldModules.MapAudit).check(world)
