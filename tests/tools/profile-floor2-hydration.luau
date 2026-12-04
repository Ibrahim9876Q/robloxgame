--!strict
-- Lune timings include decode, mesh-building Luau, and the real hydration scheduler.
-- Roblox engine mesh creation, renderer memory, and streaming are supplied by Studio profiling.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local r = require("@lune/roblox")
local task = require("@lune/task")
local process = require("@lune/process")
local fixture = require("./WorldFixture")

local services = fixture.services
local tags = services.CollectionService
local shared = services.ReplicatedStorage.Shared
local builder = fixture.load(fixture.systems.WorldBuilder)
builder.init()
builder.start()
local world = assert(services.Workspace.World)
local mobile = table.find(process.args, "phone") ~= nil
local atHub = table.find(process.args, "hub") ~= nil
local layout = fixture.load(fixture.worldModules.Layout)
local landing = assert(world.Lifts.Floor1To2:GetAttribute("ToCFrame"))
local position = if atHub then layout.floors[2].center else landing.Position
local globals = getfenv()
local module = {}
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local sextets: { [number]: number } = {}
for i = 1, #alphabet do
	sextets[string.byte(alphabet, i)] = i - 1
end

local function base64(source: buffer): buffer
	local length = buffer.len(source)
	local padding = if buffer.readu8(source, length - 2) == 61
		then 2
		elseif buffer.readu8(source, length - 1) == 61 then 1
		else 0
	local result = buffer.create(length / 4 * 3 - padding)
	for i = 0, length - 1, 4 do
		local a, b, c, d =
			buffer.readu8(source, i),
			buffer.readu8(source, i + 1),
			buffer.readu8(source, i + 2),
			buffer.readu8(source, i + 3)
		local aa, bb, cc, dd = sextets[a], sextets[b], sextets[c] or 0, sextets[d] or 0
		local output = i / 4 * 3
		buffer.writeu8(result, output, aa * 4 + math.floor(bb / 16))
		if c ~= 61 then
			buffer.writeu8(result, output + 1, bb % 16 * 16 + math.floor(cc / 4))
		end
		if d ~= 61 then
			buffer.writeu8(result, output + 2, cc % 4 * 64 + dd)
		end
	end
	return result
end

local noSignal = {
	Connect = function()
		return { Disconnect = function() end }
	end,
}
local tagged = {}
for _, part in world:GetDescendants() do
	for _, tag in { "BakedMeshVisual", "BakedMapFallback", "BakedMeshFallback" } do
		if tags:HasTag(part, tag) then
			tagged[tag] = tagged[tag] or {}
			table.insert(tagged[tag], part)
		end
	end
	if part:IsA("BasePart") then
		part.LocalTransparencyModifier = 0
	end
end

local unpackedBytes, packedBytes = 0, 0
local client = {
	CollectionService = {
		HasTag = function(_, part, tag)
			return tags:HasTag(part, tag)
		end,
		GetTagged = function(_, tag)
			return tagged[tag] or {}
		end,
		GetInstanceAddedSignal = function()
			return noSignal
		end,
		GetInstanceRemovedSignal = function()
			return noSignal
		end,
	},
	RunService = {
		IsServer = function()
			return false
		end,
	},
	EncodingService = {
		Base64Decode = function(_, source)
			packedBytes += buffer.len(source)
			return base64(source)
		end,
		GetDecompressedBufferSize = function(_, input)
			return buffer.readu32(input, 5)
		end,
		DecompressBuffer = function(_, input)
			local bytes = buffer.fromstring(serde.decompress("zstd", buffer.tostring(input)))
			unpackedBytes += buffer.len(bytes)
			return bytes
		end,
	},
}

local function loadClient(path: string, scriptObject)
	local chunk = assert(loadstring(fs.readFile(path), "=" .. path))
	setfenv(
		chunk,
		setmetatable({
			script = scriptObject,
			game = {
				GetService = function(_, name)
					return assert(client[name] or services[name], name)
				end,
			},
			require = function(source)
				return module[source] or fixture.load(source)
			end,
			task = task,
			Instance = {
				new = function(name)
					assert(name == "Weld", "Normal hydration created an unexpected " .. name)
					return setmetatable({
						ClassName = name,
						Name = name,
						children = {},
						IsA = function(_, className)
							return className == name
						end,
					}, {
						__newindex = function(joint, key, value)
							if key == "Parent" and value then
								table.insert(value.children, joint)
							end
							rawset(joint, key, value)
						end,
					})
				end,
			},
			Content = {
				fromObject = function(mesh)
					return mesh
				end,
			},
			Enum = setmetatable(
				{ CreateContentResult = { Success = "Success" } },
				{ __index = r.Enum }
			),
		}, {
			__index = function(_, key)
				return r[key] or globals[key]
			end,
		})
	)
	return chunk()
end

-- WorldFixture supplies test Instances for authored parts. Their lamp color hint
-- is benign here and uses a stub connection in place of the engine signal.
for _, anchor in tagged.BakedMeshVisual do
	anchor.GetPropertyChangedSignal = function()
		return noSignal
	end
end

module[shared.Mesh.BakedMesh] = loadClient("src/shared/Mesh/BakedMesh.luau", shared.Mesh.BakedMesh)
module[shared.Effects.Motion] = {
	floor = function(y)
		return math.clamp(math.floor(y / 220 + 0.5) + 1, 1, 3)
	end,
}
local clientMesh = { Presentation = {}, PlacementAudit = {} }
module[clientMesh.Presentation] = loadClient("src/client/Mesh/Presentation.luau", nil)
module[clientMesh.PlacementAudit] = loadClient("src/client/Mesh/PlacementAudit.luau", nil)
local loadTime, attachTime, boundsTime = 0, 0, 0
local presentation = module[clientMesh.Presentation]
local audit = module[clientMesh.PlacementAudit]
local load, attach, bounds = presentation.load, presentation.attach, audit.boundsIssue
function presentation.load(...)
	local start = os.clock()
	local result = load(...)
	loadTime += os.clock() - start
	return result
end
function presentation.attach(...)
	local start = os.clock()
	local result, connection = attach(...)
	attachTime += os.clock() - start
	return result, connection
end
function audit.boundsIssue(...)
	local start = os.clock()
	local result = bounds(...)
	boundsTime += os.clock() - start
	return result
end
local hydrator = loadClient("src/client/Mesh/Hydrator.luau", { Parent = clientMesh })
local update, stop, snapshot = hydrator.watch(world, mobile)
local floorAnchors, allKeys, infrastructure = 0, {}, {}
for _, anchor in tagged.BakedMeshVisual do
	local floor = anchor:GetAttribute("Floor")
		or module[shared.Effects.Motion].floor(anchor.Position.Y)
	if floor == 2 then
		floorAnchors += 1
		local key = anchor:GetAttribute("BakedMesh")
		allKeys[key] = true
		if key:sub(1, 4) == "map/" or anchor:GetAttribute("BakedFloorWide") == true then
			table.insert(infrastructure, anchor)
		end
	end
end
local keyCount = 0
for _ in allKeys do
	keyCount += 1
end

local start = os.clock()
local initialKB = gcinfo()
local peakKB = initialKB
update(position)
local result = snapshot()
while result.pending > 0 and os.clock() - start < 30 do
	task.wait(0.01)
	result = snapshot()
	peakKB = math.max(peakKB, gcinfo())
end
local elapsed = os.clock() - start
local settledKB = gcinfo()
peakKB = math.max(peakKB, settledKB)
assert(
	result.pending == 0 and result.hydrated > 0 and result.failed == 0,
	"Headless hydration did not complete"
)
for _, anchor in infrastructure do
	assert(
		anchor:FindFirstChild("Local Baked Visual"),
		"Missing floor-wide art: " .. anchor:GetFullName()
	)
end
print(
	string.format(
		"Floor 2 %s %s headless %.3fs; floor=%d/%d anchors/keys; eligible=%d; hydrated=%d/%d anchors/templates; infrastructure=%d; out-of-radius=%d capped=%d; Lua heap %.2f->%.2f MiB, sampled peak %.2f MiB; %d encoded / %d decoded bytes; load %.3fs attach %.3fs bounds %.3fs",
		if mobile then "phone" else "desktop",
		if atHub then "hub" else "lift",
		elapsed,
		floorAnchors,
		keyCount,
		result.eligible,
		result.hydrated,
		result.templates,
		#infrastructure,
		floorAnchors - result.eligible,
		result.eligible - result.hydrated,
		initialKB / 1024,
		settledKB / 1024,
		peakKB / 1024,
		packedBytes,
		unpackedBytes,
		loadTime,
		attachTime,
		boundsTime
	)
)
stop()
