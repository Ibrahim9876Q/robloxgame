--!strict

local fs = require("@lune/fs")
local r = require("@lune/roblox")
local task = require("@lune/task")
local EditableFixture = require("./EditableFixture")
local Format = require("../../src/shared/Mesh/MeshFormat")

local function event()
	local waiters: { thread } = {}
	local signal = {
		Wait = function()
			local current = coroutine.running()
			table.insert(waiters, current)
			coroutine.yield()
		end,
	}
	return {
		Event = signal,
		Fire = function()
			local waiting = waiters
			waiters = {}
			for _, thread in waiting do
				task.defer(thread)
			end
		end,
	}
end

local function waitFor(finished: () -> boolean)
	for _ = 1, 200 do
		if finished() then
			return
		end
		task.wait(0.001)
	end
	error("Mesh requests never completed")
end

local function data(width: number, flat: boolean?): Format.Data
	return {
		quantum = 1,
		vertices = { 0, 0, 0, width, 0, 0, 0, 1, 0, 0, 0, 1 },
		indices = { 1, 2, 3, 1, 4, 2 },
		colors = { 0x778899, 0xFF0055 },
		faceColors = { 1, 2 },
		flatShaded = flat,
	}
end

local function harness(server: boolean, initialRejections: number, worldReady: boolean?)
	local backing = EditableFixture.make(function(className: string)
		assert(className == "MeshPart")
		local part = {}
		function part:Clone()
			return table.clone(self)
		end
		function part:Destroy()
			self.destroyed = true
		end
		return part
	end, false)
	local asset = backing.assets
	local worldAdded = event()
	local hasWorld = worldReady == true
	local allocations = 0
	local creatingPart = false
	local orders, delays, warnings, failedWidths = {}, {}, {}, {}
	local fakeAsset = {}

	function fakeAsset:CreateEditableMesh()
		local _, live = backing.stats()
		assert(live == 0 and not creatingPart, "Mesh creation overlapped another request")
		allocations += 1
		if allocations <= initialRejections then
			if allocations % 2 == 0 then
				error("CreateEditableMesh exceeded the memory budget")
			end
			return nil
		end
		return asset:CreateEditableMesh()
	end

	function fakeAsset:CreateDataModelContentAsync(mesh)
		task.wait()
		local width = math.round((mesh.vertices[2] - mesh.vertices[1]).Magnitude)
		if width == 5 or width == 6 then
			failedWidths[width] = (failedWidths[width] or 0) + 1
			error(if width == 5 then "Memory budget exhausted" else "Snapshot rejected this asset")
		end
		return asset:CreateDataModelContentAsync(mesh)
	end

	function fakeAsset:CreateMeshPartAsync(content, options)
		local _, live = backing.stats()
		assert(live == 0 and not creatingPart, "CreateMeshPartAsync retained an EditableMesh")
		creatingPart = true
		task.wait()
		table.insert(orders, math.round((content.vertices[2] - content.vertices[1]).Magnitude))
		local part = asset:CreateMeshPartAsync(content, options)
		creatingPart = false
		return part
	end

	local services = {
		RunService = {
			IsServer = function()
				return server
			end,
		},
		AssetService = fakeAsset,
		Workspace = {
			FindFirstChild = function(_, name: string)
				assert(name == "World")
				return if hasWorld then {} else nil
			end,
			ChildAdded = worldAdded.Event,
		},
	}
	local load = assert(loadstring(fs.readFile("src/shared/Mesh/BakedMesh.luau"), "=BakedMesh"))
	local globals = getfenv()
	setfenv(
		load,
		setmetatable({
			game = {
				GetService = function(_, name)
					return assert(services[name])
				end,
			},
			script = { Parent = {} },
			require = function()
				return Format
			end,
			Enum = setmetatable(
				{ CreateContentResult = { Success = "Success" } },
				{ __index = r.Enum }
			),
			Content = {
				fromObject = function(mesh)
					return mesh
				end,
			},
			task = {
				defer = task.defer,
				spawn = task.spawn,
				wait = function(seconds: number)
					table.insert(delays, seconds)
					task.wait()
				end,
			},
			warn = function(message: string)
				table.insert(warnings, message)
			end,
		}, {
			__index = function(_, key)
				return r[key] or globals[key]
			end,
		})
	)
	local loader = load()
	return {
		loader = loader,
		stats = backing.stats,
		allocations = function()
			return allocations
		end,
		order = orders,
		delays = delays,
		warnings = warnings,
		failedWidths = failedWidths,
		addChild = function(isWorld: boolean)
			hasWorld = isWorld
			worldAdded:Fire()
		end,
	}
end

local rejectedServer = harness(true, 0, true)
assert(not rejectedServer.loader.available())
assert(rejectedServer.loader.part(data(2)) == nil and rejectedServer.allocations() == 0)
local queue = harness(false, 2, true)
assert(
	queue.loader.available() and queue.allocations() == 0,
	"available consumed a mesh allocation"
)
local results, completed = {}, 0
local shared = data(2)
local queued = {
	{ "effects", "effects", data(1) },
	{ "decor", "decor", shared },
	{ "second clone", "decor", shared },
	{ "other decor", "decor", data(4) },
	{ "indexed map", "map", data(3, true) },
}
for _, entry in queued do
	task.spawn(function()
		results[entry[1]] = queue.loader.part(entry[3], { name = entry[1], priority = entry[2] })
		completed += 1
	end)
end
waitFor(function()
	return completed == #queued
end)
assert(table.concat(queue.order, ",") == "3,2,4,1", "Cold mesh queue order changed")
assert(table.concat(queue.delays, ",") == "0.25,0.5", "Transient backoff changed")
assert(#queue.warnings == 0, "A recovered budget error fell back")
assert(
	results.decor ~= results["second clone"]
		and results.decor.MeshGeometry == results["second clone"].MeshGeometry
)
local map = results["indexed map"].MeshGeometry
assert(#map.vertices == 4 and #map.normals == 2, "Hard normals split the gameplay mesh")
assert(map.normals[1] == r.Vector3.zAxis and map.normals[2] == r.Vector3.yAxis)

local exhausted = data(5)
assert(queue.loader.part(exhausted, { name = "exhausted" }) == nil)
assert(queue.loader.part(exhausted, { name = "reuse fallback" }) == nil)
assert(queue.failedWidths[5] == 8 and #queue.warnings == 1)
assert(table.concat(queue.delays, ",", 3) == "0.25,0.5,1,2,2,2,2")
assert(queue.loader.part(data(6), { name = "permanent rejection" }) == nil)
assert(queue.failedWidths[6] == 1 and #queue.warnings == 2)
assert(queue.loader.part(data(7), { name = "healthy after failure" }))
local completedParts, serverLive = queue.stats()
assert(completedParts == 5 and serverLive == 0)
queue.loader.release(shared)
local fresh = assert(queue.loader.part(shared, { name = "revisited district" }))
assert(queue.stats() == completedParts + 1 and fresh.MeshGeometry ~= results.decor.MeshGeometry)

local client = harness(false, 0)
local clientPart = nil
task.spawn(function()
	clientPart = client.loader.part(data(8), { name = "client atmosphere warmup" })
end)
task.wait()
client.addChild(false)
task.wait()
assert(client.allocations() == 0, "Client started baking before World was published")
client.addChild(true)
waitFor(function()
	return clientPart ~= nil
end)
local clientParts, clientLive = client.stats()
assert(clientParts == 1 and clientLive == 0, "Client template retained editable content")

print(
	"Baked mesh queue: priority, deduplication, backoff, isolated failures, indexed normals and client handoff passed"
)
