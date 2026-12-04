--!strict

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Format = require("../src/shared/Mesh/MeshFormat")
local PrimitiveAudit = require("../src/shared/Mesh/PrimitiveAudit")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local function loadEffect(name, globals)
	local path = "src/shared/Effects/Atmosphere/" .. name .. ".luau"
	local chunk = assert(loadstring(fs.readFile(path), "@" .. path))
	return setfenv(
		chunk,
		setmetatable(globals, {
			__index = function(_, key)
				return roblox[key] or getfenv()[key]
			end,
		})
	)()
end

local created = {}
local pending = {}
local failure: string? = nil
local function instance(class)
	local object = {
		ClassName = class,
		Name = class,
		CFrame = CFrame.identity,
		Transparency = 0,
		LocalTransparencyModifier = 0,
		Size = Vector3.one,
		IsA = function(self, expected)
			return self.ClassName == expected or expected == "BasePart" and self.ClassName == "Part"
		end,
		PivotTo = function(self, frame)
			self.CFrame = frame
		end,
		Destroy = function(self)
			self.Parent = nil
			self.destroyed = true
		end,
	}
	table.insert(created, object)
	return object
end

local function part(class, name, pose, parent, size, alpha)
	local object = instance(class)
	object.Name, object.CFrame, object.Parent = name, pose, parent
	object.Size, object.Transparency = Vector3.one * size, alpha
	return object
end

local fx = {
	white = roblox.Color3.new(1, 1, 1),
	pivot = function(name, pose, parent)
		return part("Part", name, pose, parent, 0.1, 1)
	end,
	weld = function() end,
	attach = function()
		return {}
	end,
	beam = function()
		return {}
	end,
}
local baked = {
	part = function(data, options)
		assert(data.indices and options.scale)
		if options.name == failure then
			return nil
		end
		return part("MeshPart", options.name, CFrame.identity, nil, options.scale, 0)
	end,
}
local data = {
	backdrop_globe = require("../src/shared/Mesh/Data/atmosphere/backdrop_globe"),
	backdrop_rings = require("../src/shared/Mesh/Data/atmosphere/backdrop_rings"),
	backdrop_nucleus = require("../src/shared/Mesh/Data/atmosphere/backdrop_nucleus"),
}
for _, mesh in data do
	Format.bounds(mesh)
	assert(#mesh.indices <= 1500 * 3)
end
local effects =
	{ Primitives = fx, Parent = { Mesh = { BakedMesh = baked, Data = { atmosphere = data } } } }
local atmosphere = { Parent = effects }
local task = {
	defer = function(callback)
		table.insert(pending, callback)
	end,
}
local function load(name)
	return loadEffect(name, {
		script = { Parent = atmosphere },
		require = function(module)
			return assert(module)
		end,
		task = task,
		Instance = { new = instance },
		Random = {
			new = function(seed)
				local state = seed
				return {
					NextNumber = function(_, low, high)
						state = state * 16807 % 2147483647
						return low + (high - low) * state / 2147483647
					end,
				}
			end,
		},
	})
end
atmosphere.BackdropMeshes = load("BackdropMeshes")
atmosphere.Meshes = {
	part = function()
		return nil
	end,
}
effects.Textures = { bind = function() end }
effects.Geometry = {
	circle = function()
		return {}
	end,
	resize = function() end,
}
effects.CosmicStreams = {
	streak = function()
		return {}
	end,
	stepStreak = function() end,
}
effects.Cosmos = {
	orb = function(parent, name, pose, size, _, alpha)
		return part("Part", name, pose, parent, size, alpha)
	end,
}

local sky = load("Sky")
local function descendantsNamed(root, name)
	local results = {}
	for _, object in created do
		if object.Parent == root and object.Name == name then
			table.insert(results, object)
		end
	end
	return results
end

local function flush()
	for _, callback in pending do
		callback()
	end
	table.clear(pending)
end

local scene = sky.build(instance("Folder"))
assert(#descendantsNamed(scene.root, "Distant Ringed Planet") == 0)
assert(#descendantsNamed(scene.root, "Distant Planet Fallback Mount") == 0)
local offset = Vector3.new(0, 8, 93)
sky.step(scene, 0, offset, false)
flush()
local planets = descendantsNamed(scene.root, "Distant Ringed Planet")
assert(#planets == 2 and #descendantsNamed(scene.root, "Distant Planet Rings") == 2)
assert(planets[1].ClassName == "MeshPart" and planets[2].ClassName == "MeshPart")
assert(planets[1].CFrame.Position == Vector3.new(144, 141, -474))
assert(planets[2].CFrame.Position == Vector3.new(-464, 116, 394))
sky.step(scene, 0, offset + Vector3.xAxis, true)
assert(planets[2].CFrame.Position == Vector3.new(-463, 116, 394))

failure = "Distant Planet Rings"
local fallback = sky.build(instance("Folder"))
flush()
local mounts = descendantsNamed(fallback.root, "Distant Planet Fallback Mount")
assert(#mounts == 2 and #descendantsNamed(fallback.root, "Distant Ringed Planet") == 0)
for _, mount in mounts do
	local sphere = assert(descendantsNamed(mount, "Fallback Glow")[1])
	assert(mount.Transparency == 1 and sphere.ClassName == "SphereHandleAdornment")
end

local core = fx.pivot("StormOrb", CFrame.identity, instance("Folder"))
local fade = atmosphere.BackdropMeshes.glow(core, 9.5, fx.white, 0.04)
fade(0.35)
assert(#descendantsNamed(core, "Blender Sky Glow") == 0)
flush()
local glow = assert(descendantsNamed(core, "Blender Sky Glow")[1])
assert(glow.Transparency == 0.35 and core.Transparency == 1)
fade(0.56)
assert(glow.Transparency == 0.56)
for _, object in created do
	if object.Parent then
		assert(not PrimitiveAudit.area(scene.root, object, true), object.Name)
	end
end
print(
	"Backdrop: baked layers, cold startup, camera tracking, fallback and client primitive audit passed"
)
