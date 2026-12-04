--!strict

local Format = require(script.Parent.MeshFormat)
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")

export type Data = Format.Data
export type Priority = "map" | "decor" | "effects"

export type Props = {
	name: string?,
	priority: Priority?,
	parent: Instance?,
	cframe: CFrame?,
	scale: (number | Vector3)?,
	collisionFidelity: Enum.CollisionFidelity?,
	canCollide: boolean?,
	canTouch: boolean?,
	canQuery: boolean?,
	castShadow: boolean?,
	material: Enum.Material?,
	color: Color3?,
	transparency: number?,
	doubleSided: boolean?,
}

type Template = { part: MeshPart, center: Vector3 }
type CacheEntry = { template: Template?, waiters: { thread }?, priority: number }
type Request = { data: Data, fidelity: Enum.CollisionFidelity, label: string, entry: CacheEntry }

local ATTEMPTS = 8
local priorityRank: { [Priority]: number } = { map = 3, decor = 2, effects = 1 }
local server = RunService:IsServer()

local BakedMesh = {}
local cache: { [Data]: { [Enum.CollisionFidelity]: CacheEntry } } = {}
setmetatable(cache, { __mode = "k" })
local requests: { Request } = {}
local working = false

function BakedMesh.available(): boolean
	-- Roblox returning nil from CreateEditableMesh is a budget result, not a capability check.
	return not server
		and type(AssetService.CreateEditableMesh) == "function"
		and type(AssetService.CreateDataModelContentAsync) == "function"
		and type(AssetService.CreateMeshPartAsync) == "function"
end

-- The hydrator holds its own template while a key is active. It drops the
-- builder's copy immediately so leaving a district can release every mesh.
function BakedMesh.release(sourceData: unknown)
	if type(sourceData) ~= "table" then
		return
	end
	local entries = cache[sourceData :: Data]
	if not entries then
		return
	end
	for fidelity, entry in entries do
		if not entry.waiters then
			if entry.template then
				entry.template.part:Destroy()
			end
			entries[fidelity] = nil
		end
	end
end

local function vector(values: { number }): Vector3
	return Vector3.new(values[1], values[2], values[3])
end

local function build(data: Data, fidelity: Enum.CollisionFidelity): (Template?, string?)
	local low, high = Format.bounds(data)
	local center = (vector(low) + vector(high)) * 0.5
	local editable = AssetService:CreateEditableMesh()
	if not editable then
		return nil, "EditableMesh memory budget exhausted"
	end
	local success, result = pcall(function(): Content
		local ids: { number } = table.create(#data.vertices / 3)
		local positions: { Vector3 }? = if data.flatShaded
			then table.create(#data.vertices / 3)
			else nil
		for i = 1, #data.vertices, 3 do
			local position = Vector3.new(
				data.vertices[i],
				data.vertices[i + 1],
				data.vertices[i + 2]
			) * data.quantum - center
			local vertex = (i + 2) / 3
			ids[vertex] = editable:AddVertex(position)
			if positions then
				positions[vertex] = position
			end
		end
		local palette: { number } = table.create(#data.colors)
		for i, value in data.colors do
			local color = Color3.fromRGB(
				bit32.extract(value, 16, 8),
				bit32.extract(value, 8, 8),
				bit32.extract(value, 0, 8)
			)
			palette[i] = editable:AddColor(color, 1)
		end
		for i = 1, #data.indices, 3 do
			local a, b, c = Format.triangleColors(data, i)
			local first, second, third = data.indices[i], data.indices[i + 1], data.indices[i + 2]
			local face = editable:AddTriangle(ids[first], ids[second], ids[third])
			editable:SetFaceColors(face, { palette[a], palette[b], palette[c] })
			if positions then
				local origin = positions[first]
				local normal = (positions[second] - origin):Cross(positions[third] - origin)
				if normal.Magnitude > 0 then
					local normalId = editable:AddNormal(normal.Unit)
					editable:SetFaceNormals(face, { normalId, normalId, normalId })
				end
			end
		end
		editable:RemoveUnused()
		local status, snapshot =
			AssetService:CreateDataModelContentAsync(Content.fromObject(editable))
		assert(status == Enum.CreateContentResult.Success, tostring(status))
		return snapshot
	end)
	-- Static snapshot content outlives the editable object on either side.
	editable:Destroy()
	if not success then
		error(result)
	end
	local part = AssetService:CreateMeshPartAsync(result, {
		CollisionFidelity = fidelity,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	return { part = part, center = center }, nil
end

local function buildWithBackoff(request: Request): Template?
	local delaySeconds = 0.25
	for attempt = 1, ATTEMPTS do
		local ok, result, reason = pcall(build, request.data, request.fidelity)
		if ok and result then
			return result
		end
		local failure = tostring(if ok then reason else result)
		local message = string.lower(failure)
		local memory = string.find(message, "memory budget", 1, true)
			or string.find(message, "memory limit", 1, true)
			or string.find(message, "out of memory", 1, true)
		if not memory or attempt == ATTEMPTS then
			warn(
				string.format(
					"BakedMesh fell back for %s after %d attempt(s): %s",
					request.label,
					attempt,
					failure
				)
			)
			return nil
		end
		task.wait(delaySeconds)
		delaySeconds = math.min(delaySeconds * 2, 2)
	end
	return nil
end

local function drain()
	if not server then
		local workspace = game:GetService("Workspace")
		while not workspace:FindFirstChild("World") do
			-- The server builds ground, then decor, before publishing World.
			workspace.ChildAdded:Wait()
		end
	end
	while #requests > 0 do
		local nextIndex = 1
		for i = 2, #requests do
			if requests[i].entry.priority > requests[nextIndex].entry.priority then
				nextIndex = i
			end
		end
		local request = assert(table.remove(requests, nextIndex), "Missing mesh request")
		local entry = request.entry
		entry.template = buildWithBackoff(request)
		local waiters = entry.waiters
		entry.waiters = nil
		if waiters then
			for _, waiter in waiters do
				if coroutine.status(waiter) == "suspended" then
					task.spawn(waiter)
				end
			end
		end
	end
	working = false
end

local function template(data: Data, fidelity: Enum.CollisionFidelity, options: Props): Template?
	local entries = cache[data]
	if not entries then
		entries = {}
		cache[data] = entries
	end
	local priority = if options.priority
		then priorityRank[options.priority]
		elseif server then 2
		else 1
	local entry = entries[fidelity]
	if entry then
		entry.priority = math.max(entry.priority, priority)
	else
		local fresh: CacheEntry = { waiters = {}, priority = priority }
		entry = fresh
		entries[fidelity] = fresh
		table.insert(requests, {
			data = data,
			fidelity = fidelity,
			label = options.name or "unnamed asset",
			entry = fresh,
		})
		if not working then
			working = true
			task.defer(drain)
		end
	end
	local waiters = entry.waiters
	if waiters then
		local waiter = coroutine.running()
		table.insert(waiters, waiter)
		coroutine.yield()
	end
	return entry.template
end

function BakedMesh.part(sourceData: unknown, props: Props?): MeshPart?
	if type(sourceData) ~= "table" or not BakedMesh.available() then
		return nil
	end
	local data = sourceData :: Data
	local options: Props = props or {}
	local collide = if options.canCollide ~= nil
		then options.canCollide
		else data.collidable == true
	local fidelity = options.collisionFidelity
		or (if collide then Enum.CollisionFidelity.Hull else Enum.CollisionFidelity.Box)
	local clone: MeshPart? = nil
	local ok, result = pcall(function(): MeshPart?
		local source = template(data, fidelity, options)
		if not source then
			return nil
		end
		local part = source.part:Clone()
		clone = part
		local requested = options.scale
		local scale = if typeof(requested) == "Vector3"
			then requested
			else Vector3.one * (requested or 1)
		local size = source.part.Size * scale
		part.Size =
			Vector3.new(math.max(0.05, size.X), math.max(0.05, size.Y), math.max(0.05, size.Z))
		local offset = CFrame.new(source.center * scale)
		local origin = options.cframe
			or (if data.origin then CFrame.new(vector(data.origin)) else CFrame.identity)
		part.PivotOffset = offset:Inverse()
		part.CFrame = origin * offset
		part.Name = options.name or "Blender Mesh"
		part.Material = options.material
			or (if data.emissive then Enum.Material.Neon else Enum.Material.SmoothPlastic)
		part.Color = options.color or Color3.new(1, 1, 1)
		part.Transparency = options.transparency or 0
		part.DoubleSided = options.doubleSided == true
		part.Anchored = true
		part.CanCollide = collide
		part.CanQuery = if options.canQuery ~= nil then options.canQuery else collide
		part.CanTouch = options.canTouch == true
		part.CastShadow = options.castShadow == true
		part.Parent = options.parent
		return part
	end)
	if not ok then
		if clone then
			clone:Destroy()
		end
		warn(string.format("BakedMesh placement fell back: %s", tostring(result)))
		return nil
	end
	return result
end

return BakedMesh
