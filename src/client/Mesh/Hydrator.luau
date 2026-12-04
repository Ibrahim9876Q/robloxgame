--!strict

local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Placement = require(Shared.Mesh.BakedPlacement)
local Motion = require(Shared.Effects.Motion)
local Presentation = require(script.Parent.Presentation)

local Hydrator = {}
local MAP_FALLBACK = "BakedMapFallback"
type Record = {
	anchor: BasePart,
	key: string,
	floor: number,
	map: boolean,
	groupKey: string?,
	visual: BasePart?,
	color: RBXScriptConnection?,
	active: boolean,
	rank: number,
}
type Group =
	{ key: string, members: { [Record]: boolean }, template: MeshPart?, attempted: boolean }

local function removeVisual(record: Record)
	if record.color then
		record.color:Disconnect()
		record.color = nil
	end
	if record.visual then
		record.visual:Destroy()
		record.visual = nil
	end
end

local function draw(record: Record, template: MeshPart?)
	removeVisual(record)
	if record.anchor.Parent and (template ~= nil or not record.map) then
		record.visual, record.color = Presentation.attach(record.anchor, record.key, template)
	end
end

function Hydrator.watch(world: Instance, mobile: boolean): ((Vector3?) -> (), () -> ())
	local radius, gap = if mobile then 220 else 300, 40
	local instanceLimit, templateLimit = if mobile then 170 else 310, if mobile then 16 else 28
	local records: { [BasePart]: Record? } = {}
	local groups: { [string]: Group? } = {}
	local failed: { [string]: boolean } = {}
	local fallbackParts: { [BasePart]: { floor: number, original: number }? } = {}
	local fallbackFloor: number? = nil
	local currentFloor: number? = nil
	local wanted: { [Record]: boolean } = {}
	local admitted: { [string]: boolean } = {}
	local candidates: { Record } = {}
	local loadOrder: { Group } = {}
	local working, closed = false, false

	local function joinFallback(instance: Instance)
		if
			instance:IsA("BasePart")
			and instance:IsDescendantOf(world)
			and not fallbackParts[instance]
		then
			local floor = instance:GetAttribute("Floor")
			if typeof(floor) == "number" then
				fallbackParts[instance] = { floor = floor, original = instance.Transparency }
				if fallbackFloor == floor then
					instance.Transparency = 0
				end
			end
		end
	end

	local function leaveFallback(instance: Instance)
		if instance:IsA("BasePart") then
			local entry = fallbackParts[instance]
			if entry then
				instance.Transparency = entry.original
				fallbackParts[instance] = nil
			end
		end
	end

	local function showFallback(floor: number?)
		if floor == fallbackFloor then
			return
		end
		fallbackFloor = floor
		for part, entry in fallbackParts do
			if entry then
				part.Transparency = if floor == entry.floor then 0 else entry.original
			end
		end
	end

	local function refreshMap()
		if currentFloor and world:GetAttribute("GroundMode") == "Mesh" then
			local any = false
			for _, record in records do
				if
					record
					and record.map
					and record.floor == currentFloor
					and record.key:find("_surface", 1, true)
				then
					any = true
					if not record.visual then
						showFallback(currentFloor)
						return
					end
				end
			end
			if not any then
				showFallback(currentFloor)
				return
			end
		end
		showFallback(nil)
	end

	local function detach(record: Record)
		local key = record.groupKey
		local group = key and groups[key]
		if group then
			group.members[record] = nil
		end
		record.groupKey = nil
	end

	local function releaseEmpty()
		for key, group in groups do
			if group and next(group.members) == nil then
				if group.template then
					group.template:Destroy()
				end
				groups[key] = nil
			end
		end
	end

	local function join(instance: Instance)
		if
			not instance:IsA("BasePart")
			or not instance:IsDescendantOf(world)
			or records[instance]
		then
			return
		end
		local key = instance:GetAttribute("BakedMesh")
		if typeof(key) ~= "string" then
			return
		end
		local floor = instance:GetAttribute("Floor")
		records[instance] = {
			anchor = instance,
			key = key,
			floor = if typeof(floor) == "number" then floor else Motion.floor(instance.Position.Y),
			map = key:sub(1, 4) == "map/",
			active = false,
			rank = 0,
		}
	end

	local function leave(instance: Instance)
		if not instance:IsA("BasePart") then
			return
		end
		local record = records[instance]
		if record then
			detach(record)
			removeVisual(record)
			records[instance] = nil
			releaseEmpty()
			refreshMap()
		end
	end

	local connections = {
		CollectionService:GetInstanceAddedSignal(Placement.tag):Connect(join),
		CollectionService:GetInstanceRemovedSignal(Placement.tag):Connect(leave),
		CollectionService:GetInstanceAddedSignal(MAP_FALLBACK):Connect(joinFallback),
		CollectionService:GetInstanceRemovedSignal(MAP_FALLBACK):Connect(leaveFallback),
	}
	for _, instance in CollectionService:GetTagged(Placement.tag) do
		join(instance)
	end
	for _, instance in CollectionService:GetTagged(MAP_FALLBACK) do
		joinFallback(instance)
	end

	local function drain()
		while not closed do
			local pending: Group? = nil
			for _, group in loadOrder do
				if not group.attempted and groups[group.key] == group then
					pending = group
					break
				end
			end
			if not pending then
				break
			end
			pending.attempted = true
			local template = Presentation.load(pending.key)
			if not template then
				failed[pending.key] = true
			elseif closed or groups[pending.key] ~= pending then
				template:Destroy()
			else
				pending.template = template
				for record in pending.members do
					draw(record, template)
				end
				refreshMap()
			end
		end
		working = false
	end

	local function groupFor(key: string): Group
		local existing = groups[key]
		if existing then
			return existing
		end
		local created: Group = { key = key, members = {}, attempted = false }
		groups[key] = created
		return created
	end

	local function update(position: Vector3?)
		if closed then
			return
		end
		table.clear(wanted)
		table.clear(admitted)
		table.clear(candidates)
		table.clear(loadOrder)
		currentFloor = if position then Motion.floor(position.Y) else nil
		if position then
			for _, record in records do
				if record and record.floor == currentFloor then
					local offset = record.anchor.Position - position
					local distance = Vector2.new(offset.X, offset.Z).Magnitude
					local boundary = radius + (if record.active then gap else 0)
					if record.map or distance <= boundary then
						record.rank = if record.map
							then -1
							else distance - (if record.active then 22 else 0)
						table.insert(candidates, record)
					end
				end
			end
		end
		table.sort(candidates, function(a, b)
			return a.rank < b.rank
		end)
		local keys = 0
		for i = 1, math.min(#candidates, instanceLimit) do
			local record = candidates[i]
			local key = record.key
			wanted[record] = true
			if not failed[key] and (admitted[key] or keys < templateLimit) then
				local group = groupFor(key)
				if not admitted[key] then
					admitted[key] = true
					keys += 1
					if not group.attempted then
						table.insert(loadOrder, group)
					end
				end
				if record.groupKey ~= key then
					record.groupKey = key
					group.members[record] = true
					draw(record, group.template)
				end
			elseif record.groupKey or not record.active then
				detach(record)
				draw(record, nil)
			end
			record.active = true
		end
		for _, record in records do
			if record and record.active and not wanted[record] then
				record.active = false
				detach(record)
				removeVisual(record)
			end
		end
		releaseEmpty()
		refreshMap()
		if #loadOrder > 0 and not working then
			working = true
			task.defer(drain)
		end
	end

	local function stop()
		closed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, record in records do
			if record then
				detach(record)
				removeVisual(record)
			end
		end
		releaseEmpty()
		showFallback(nil)
	end
	return update, stop
end

return Hydrator
