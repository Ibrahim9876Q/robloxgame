--!strict

local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Placement = require(Shared.Mesh.BakedPlacement)
local Motion = require(Shared.Effects.Motion)
local Presentation = require(script.Parent.Presentation)
local PlacementAudit = require(script.Parent.PlacementAudit)

local Hydrator = {}
local MAP_FALLBACK = "BakedMapFallback"
type Record = {
	anchor: BasePart,
	key: string,
	floor: number,
	map: boolean,
	floorWide: boolean,
	fallbackGroup: string?,
	groupKey: string?,
	visual: BasePart?,
	color: RBXScriptConnection?,
	active: boolean,
	rank: number,
	placementWarned: boolean?,
}
type Group =
	{ key: string, members: { [Record]: boolean }, template: MeshPart?, attempted: boolean }
type AuthoredFallback = {
	group: string,
	original: number,
	visibleTransparency: number?,
	shown: boolean?,
}
export type Snapshot = {
	eligible: number,
	hydrated: number,
	pending: number,
	failed: number,
	templates: number,
}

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

local function warnPlacement(record: Record, issue: string?)
	if issue and not record.placementWarned then
		record.placementWarned = true
		warn(
			`[BakedMesh] {issue}: {record.anchor:GetFullName()} ({record.key}) at {record.anchor.Position}`
		)
	end
end

local function draw(record: Record, template: MeshPart?)
	removeVisual(record)
	if record.anchor.Parent and (template ~= nil or not record.map) then
		record.visual, record.color = Presentation.attach(record.anchor, record.key, template)
		if record.visual and not record.placementWarned then
			warnPlacement(
				record,
				PlacementAudit.originIssue(record.anchor)
					or PlacementAudit.boundsIssue(record.anchor)
			)
		end
	end
end

function Hydrator.watch(
	world: Instance,
	mobile: boolean
): ((Vector3?) -> (), () -> (), () -> Snapshot)
	local radius, gap = if mobile then 220 else 300, 40
	-- A floor holds up to ~620 anchors and ~75 unique meshes (Phase 12); desktop draws all of them.
	local instanceLimit, templateLimit = if mobile then 420 else 760, if mobile then 56 else 96
	local records: { [BasePart]: Record? } = {}
	local groups: { [string]: Group? } = {}
	local failed: { [string]: boolean } = {}
	local fallbackParts: { [BasePart]: { floor: number, original: number }? } = {}
	local authoredFallbacks: { [BasePart]: AuthoredFallback? } = {}
	local failedFallbackGroups: { [string]: boolean } = {}
	local fallbackFloor: number? = nil
	local currentFloor: number? = nil
	local wanted: { [Record]: boolean } = {}
	local admitted: { [string]: boolean } = {}
	local candidates: { Record } = {}
	local loadOrder: { Group } = {}
	local working, closed = false, false

	local function joinAuthoredFallback(instance: Instance)
		if
			instance:IsA("BasePart")
			and instance:IsDescendantOf(world)
			and not authoredFallbacks[instance]
		then
			local group = instance:GetAttribute("BakedFallbackGroup")
			if typeof(group) == "string" then
				local visible = instance:GetAttribute("BakedFallbackVisibleTransparency")
				local transparency = if typeof(visible) == "number" then visible else nil
				authoredFallbacks[instance] = {
					group = group,
					original = if transparency
						then instance.Transparency
						else instance.LocalTransparencyModifier,
					visibleTransparency = transparency,
				}
				if not transparency then
					instance.LocalTransparencyModifier = 1
				end
			end
		end
	end

	local function leaveAuthoredFallback(instance: Instance)
		if instance:IsA("BasePart") then
			local entry = authoredFallbacks[instance]
			if entry then
				if entry.visibleTransparency then
					instance.Transparency = entry.original
				else
					instance.LocalTransparencyModifier = entry.original
				end
				authoredFallbacks[instance] = nil
			end
		end
	end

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
			for _, record in records do
				if
					record
					and record.map
					and record.floor == currentFloor
					and failed[record.key]
					and record.key:find("_surface", 1, true)
				then
					showFallback(currentFloor)
					return
				end
			end
		end
		showFallback(nil)
	end

	local function refreshAuthoredFallbacks()
		if next(authoredFallbacks) == nil then
			return
		end
		table.clear(failedFallbackGroups)
		for _, record in records do
			if record and record.active and record.fallbackGroup and failed[record.key] then
				failedFallbackGroups[record.fallbackGroup] = true
			end
		end
		for part, entry in authoredFallbacks do
			if entry then
				local show = failedFallbackGroups[entry.group] == true
				if show ~= entry.shown then
					entry.shown = show
					if entry.visibleTransparency then
						part.Transparency = if show
							then entry.visibleTransparency
							else entry.original
					else
						part.LocalTransparencyModifier = if show then entry.original else 1
					end
				end
			end
		end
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
		local fallback = instance:GetAttribute("BakedFallbackGroup")
		local map = key:sub(1, 4) == "map/"
		records[instance] = {
			anchor = instance,
			key = key,
			floor = if typeof(floor) == "number" then floor else Motion.floor(instance.Position.Y),
			map = map,
			floorWide = map or instance:GetAttribute("BakedFloorWide") == true,
			fallbackGroup = if typeof(fallback) == "string" then fallback else nil,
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
			refreshAuthoredFallbacks()
		end
	end

	local connections = {
		CollectionService:GetInstanceAddedSignal(Placement.tag):Connect(join),
		CollectionService:GetInstanceRemovedSignal(Placement.tag):Connect(leave),
		CollectionService:GetInstanceAddedSignal(MAP_FALLBACK):Connect(joinFallback),
		CollectionService:GetInstanceRemovedSignal(MAP_FALLBACK):Connect(leaveFallback),
		CollectionService:GetInstanceAddedSignal(Placement.fallbackTag)
			:Connect(joinAuthoredFallback),
		CollectionService:GetInstanceRemovedSignal(Placement.fallbackTag)
			:Connect(leaveAuthoredFallback),
	}
	for _, instance in CollectionService:GetTagged(Placement.tag) do
		join(instance)
	end
	for _, instance in CollectionService:GetTagged(MAP_FALLBACK) do
		joinFallback(instance)
	end
	for _, instance in CollectionService:GetTagged(Placement.fallbackTag) do
		joinAuthoredFallback(instance)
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
				if not closed then
					refreshMap()
					refreshAuthoredFallbacks()
				end
			elseif closed or groups[pending.key] ~= pending then
				template:Destroy()
			else
				pending.template = template
				for record in pending.members do
					draw(record, template)
				end
				refreshMap()
				refreshAuthoredFallbacks()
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
					if record.floorWide or distance <= boundary then
						record.rank = if record.map
							then -1
							elseif record.floorWide then -0.5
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
					if group.template then
						draw(record, group.template)
					end
				end
			elseif failed[key] and (record.groupKey or not record.active) then
				-- Only a mesh that failed to build shows its primitive fallback.
				detach(record)
				draw(record, nil)
			elseif record.groupKey or record.visual then
				-- Over the unique-mesh cap (phones): hide rather than show a placeholder block.
				detach(record)
				removeVisual(record)
			end
			record.active = true
			if record.visual and not record.placementWarned then
				warnPlacement(
					record,
					PlacementAudit.originIssue(record.anchor)
						or PlacementAudit.visualIssue(record.anchor, record.visual)
				)
			end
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
		refreshAuthoredFallbacks()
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
		for part in authoredFallbacks do
			leaveAuthoredFallback(part)
		end
	end
	local function snapshot(): Snapshot
		local result: Snapshot =
			{ eligible = #candidates, hydrated = 0, pending = 0, failed = 0, templates = 0 }
		for record in wanted do
			if failed[record.key] then
				result.failed += 1
			elseif record.groupKey then
				if record.visual then
					result.hydrated += 1
				else
					result.pending += 1
				end
			end
		end
		for _, group in groups do
			if group and group.template then
				result.templates += 1
			end
		end
		return result
	end
	return update, stop, snapshot
end

return Hydrator
