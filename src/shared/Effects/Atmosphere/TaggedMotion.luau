--!strict

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local TaggedMotion = {}
local TURN = math.pi * 2
type Kind = "FloatingBoard" | "DecorBanner" | "DecorOrb" | "DecorTreeMote"
type Entry = {
	kind: Kind,
	item: Model | BasePart,
	rest: CFrame,
	phase: number,
	period: number,
	face: BasePart?,
	faceRest: CFrame?,
	trail: Trail?,
	orbitCenter: Vector3?,
}
local RANGES: { [Kind]: number } =
	{ FloatingBoard = 235, DecorBanner = 145, DecorOrb = 170, DecorTreeMote = 120 }

local function restore(entry: Entry)
	local item = entry.item
	if item:IsDescendantOf(Workspace) and (not item:IsA("Model") or item.PrimaryPart) then
		item:PivotTo(entry.rest)
	end
	local face, rest = entry.face, entry.faceRest
	if face and rest and face:IsDescendantOf(Workspace) then
		face:PivotTo(rest)
	end
	local trail = entry.trail
	if trail then
		trail.Enabled = false
		trail:Clear()
	end
end

local function syncFace(entry: Entry)
	local model = entry.item
	local reference = model:FindFirstChild("BoardFace")
	local face = if reference and reference:IsA("ObjectValue") then reference.Value else nil
	local nextFace = if face
			and face:IsA("BasePart")
			and face:IsDescendantOf(Workspace)
			and not face:IsDescendantOf(model)
		then face
		else nil
	if nextFace == entry.face then
		return
	end
	local oldFace, oldRest = entry.face, entry.faceRest
	if oldFace and oldRest and oldFace:IsDescendantOf(Workspace) then
		oldFace:PivotTo(oldRest)
	end
	entry.face = nextFace
	entry.faceRest = if nextFace then nextFace:GetPivot() else nil
end

local function animate(entry: Entry, time: number)
	local rest = entry.rest
	local angle = time * TURN / entry.period + entry.phase
	local pivot: CFrame
	if entry.kind == "FloatingBoard" then
		local origin = entry.faceRest or rest
		local floated = (origin + Vector3.yAxis * (0.21 + 0.21 * math.sin(angle)))
			* CFrame.Angles(
				0.006 * math.cos(angle),
				0.008 * math.sin(angle),
				0.0065 * math.sin(angle + 0.8)
			)
		local face = entry.face
		if face and face.Parent then
			face:PivotTo(floated)
		end
		pivot = floated * origin:ToObjectSpace(rest)
	elseif entry.kind == "DecorBanner" then
		pivot = rest * CFrame.Angles(0.13 * math.sin(angle) + 0.04 * math.cos(angle * 2), 0, 0)
	elseif entry.kind == "DecorTreeMote" and entry.orbitCenter then
		local center = entry.orbitCenter
		local orbit = CFrame.Angles(0, time * 0.65 + entry.phase, 0)
		pivot = CFrame.new(center + Vector3.yAxis * (0.42 * math.sin(angle)))
			* orbit
			* CFrame.new(-center)
			* rest
	else
		pivot = (rest + Vector3.yAxis * (0.32 * math.sin(angle))) * CFrame.Angles(0, angle * 0.4, 0)
	end
	entry.item:PivotTo(pivot)
	if entry.trail and not entry.trail.Enabled then
		entry.trail.Enabled = true
	end
end

function TaggedMotion.track(): ((Vector3, boolean) -> (), (number, boolean) -> (), () -> ())
	local tracked: { [Instance]: Entry } = {}
	local active: { [Instance]: Entry } = {}
	local pendingBoards: { [Model]: boolean } = {}
	local connections: { RBXScriptConnection } = {}

	local function remove(instance: Instance)
		if instance:IsA("Model") then
			pendingBoards[instance] = nil
		end
		local entry = active[instance]
		if entry then
			active[instance] = nil
			restore(entry)
		end
		tracked[instance] = nil
	end

	local function add(item: Instance, kind: string)
		if not item:IsDescendantOf(Workspace) or tracked[item] then
			return
		end
		if not item:IsA("Model") and not item:IsA("BasePart") then
			return
		end
		if kind == "FloatingBoard" then
			if not item:IsA("Model") then
				return
			end
			local primary = item.PrimaryPart
			if not primary or not primary:IsDescendantOf(item) then
				-- A gate model and its tag can arrive before its sign.
				pendingBoards[item] = true
				return
			end
		elseif not item:IsA("BasePart") then
			return
		end
		local rest = item:GetPivot()
		local position = rest.Position
		local index = (position.X * 0.67 + position.Z * 0.39 + position.Y * 0.27) % 1
		local orbit = item:GetAttribute("OrbitCenter")
		tracked[item] = {
			item = item,
			kind = kind :: Kind,
			rest = rest,
			phase = index * TURN,
			period = 3.5 + index * 1.5,
			trail = if kind == "DecorTreeMote" then item:FindFirstChildOfClass("Trail") else nil,
			orbitCenter = if typeof(orbit) == "Vector3" then orbit else nil,
		}
	end
	local tags: { Kind } = { "FloatingBoard", "DecorBanner", "DecorOrb", "DecorTreeMote" }
	for _, kind in tags do
		table.insert(
			connections,
			CollectionService:GetInstanceAddedSignal(kind):Connect(function(item)
				add(item, kind)
			end)
		)
		table.insert(connections, CollectionService:GetInstanceRemovedSignal(kind):Connect(remove))
		for _, instance in CollectionService:GetTagged(kind) do
			add(instance, kind)
		end
	end

	return function(position: Vector3, reduced: boolean)
		if reduced then
			return
		end
		for model in pendingBoards do
			local primary = model.PrimaryPart
			if primary and primary:IsDescendantOf(model) then
				pendingBoards[model] = nil
				add(model, "FloatingBoard")
			end
		end
		for instance, entry in tracked do
			local offset = position - entry.rest.Position
			local limit = RANGES[entry.kind] + (if active[instance] then 12 else 0)
			if offset:Dot(offset) <= limit * limit then
				if entry.kind == "FloatingBoard" then
					syncFace(entry)
				end
				active[instance] = entry
			elseif active[instance] then
				active[instance] = nil
				restore(entry)
			end
		end
	end, function(time: number, reduced: boolean)
		for instance, entry in active do
			if reduced then
				active[instance] = nil
				restore(entry)
			elseif not instance:IsA("Model") or instance.PrimaryPart then
				animate(entry, time)
			end
		end
	end, function()
		for _, connection in connections do
			connection:Disconnect()
		end
		for instance in tracked do
			remove(instance)
		end
		table.clear(pendingBoards)
	end
end

return TaggedMotion
