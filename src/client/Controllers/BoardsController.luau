--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)

local UI = script.Parent.Parent.UI
local Scope = require(UI.Scope)
local BoardViews = require(UI.BoardViews)
local InfoText = require(UI.InfoText)
local InfoBoard = require(UI.InfoBoard)
local AchievementsBoard = require(UI.AchievementsBoard)
local WorldContext = require(UI.WorldContext)
local WorldPanels = require(UI.WorldPanels)
local WayfindingBoard = require(UI.WayfindingBoard)
local Budget = require(UI.WorldGuiBudget)
local StateController = require(script.Parent.StateController)

type Entry = {
	folder: string,
	name: string,
	child: string?,
	build: (BasePart) -> WorldPanels.View,
	hidden: ((Types.ClientState) -> boolean)?,
	resident: boolean,
	anchor: BasePart?,
	view: WorldPanels.View?,
	lastState: Types.ClientState?,
	distance: number,
	retryAt: number,
}

local BoardsController = {}

local function buildEntries(): { Entry }
	local entries: { Entry } = {}
	local function add(
		folder: string,
		name: string,
		child: string?,
		build: (BasePart) -> WorldPanels.View,
		hidden: ((Types.ClientState) -> boolean)?
	)
		table.insert(entries, {
			folder = folder,
			name = name,
			child = child,
			build = build,
			hidden = hidden,
			resident = hidden == nil,
			anchor = nil,
			view = nil,
			lastState = nil,
			distance = math.huge,
			retryAt = 0,
		})
	end
	for id, spec in BoardViews do
		add("Boards", id, nil, function(anchor)
			return WorldPanels.board(anchor, id, spec)
		end)
	end
	add("Boards", "Achievements", nil, AchievementsBoard.new)
	for id, info in InfoText do
		add("InfoBoards", id, nil, function(anchor)
			local surface = WorldPanels.surface("Info_" .. id, anchor)
			return { gui = surface, draw = InfoBoard.new(surface, info) }
		end)
	end
	for floor = 1, WayfindingBoard.floorCount do
		add("InfoBoards", "floor" .. floor, nil, function(anchor)
			local surface = WorldPanels.surface("Directory_" .. floor, anchor)
			return {
				gui = surface,
				draw = WayfindingBoard.directory(surface, floor),
				interactive = true,
			}
		end)
	end
	for _, altar in Config.RuneAltars do
		for _, right in { false, true } do
			add("RuneAltars", altar.id, nil, function(anchor)
				return WorldPanels.altar(anchor, altar, right)
			end)
		end
	end
	for _, zone in Config.Zones do
		add("Gates", zone.id, "Sign", function(anchor)
			local surface = WorldPanels.surface("Route_" .. zone.id, anchor)
			return { gui = surface, draw = WayfindingBoard.route(surface, zone) }
		end)
	end

	local activities = {
		{ zone = "storm_spire", folder = "Pads", part = "EnergyPad", title = "Storm Charge" },
		{ zone = "aura_shrine", folder = "Pads", part = "TitleRoll", title = "Title Roll" },
		{
			zone = "starfall_isle",
			folder = "Fields",
			part = "star_field",
			title = "Starfall Field",
		},
		{ zone = "starfall_isle", folder = "Pads", part = "GalaxyFeed", title = "Galaxy Feed" },
		{ zone = "lunar_crater", folder = "Moon", part = "Node1", title = "Moonstone Mining" },
		{ zone = "comet_reach", folder = "Comets", part = "Landing1", title = "Comet Recovery" },
		{
			zone = "nebula_drift",
			folder = "Fields",
			part = "nebula_field",
			title = "Nebula Siphon",
		},
		{ zone = "solar_array", folder = "Pads", part = "SolarFocus", title = "Solar Charge" },
		{
			zone = "void_singularity",
			folder = "Pads",
			part = "VoidFeed",
			title = "Void Conversion",
		},
		{
			zone = "constellation_peak",
			folder = "Constellation",
			part = "Pad1",
			title = "Constellation Trace",
		},
	}
	local zones: { [string]: Types.ZoneDef } = {}
	for _, zone in Config.Zones do
		zones[zone.id] = zone
	end
	for _, activity in activities do
		local zone = zones[activity.zone]
		add(activity.folder, activity.part, nil, function(anchor)
			return WorldPanels.activityRequirement(anchor, zone, activity.title)
		end, function(state)
			return state.data.zones[zone.id] == true
		end)
	end
	return entries
end

local function unmount(entry: Entry)
	local view = entry.view
	if view then
		entry.view = nil
		Budget.detach(view.gui)
	end
	entry.lastState = nil
end

local function nearer(a: Entry, b: Entry): boolean
	return a.distance < b.distance
end

local function render(entry: Entry, state: Types.ClientState?)
	local view = entry.view
	if view and view.draw and state and entry.lastState ~= state then
		view.draw(state)
		view.gui.Enabled = true
		entry.lastState = state
	end
end

local function target(entry: Entry, folder: Instance?): BasePart?
	local instance = if folder then folder:FindFirstChild(entry.name) else nil
	local child = entry.child
	if instance and child then
		instance = instance:FindFirstChild(child)
	end
	local part = if instance and instance:IsA("BasePart") then instance else nil
	if entry.folder == "Boards" and entry.name == "Achievements" then
		if folder and part and part:GetAttribute("MapBoard") == nil then
			for _, sibling in folder:GetChildren() do
				if sibling:IsA("BasePart") and sibling:GetAttribute("MapBoard") == entry.name then
					return AchievementsBoard.anchor(folder, sibling)
				end
			end
		end
		return AchievementsBoard.anchor(folder, part)
	end
	return part
end

function BoardsController.init() end

function BoardsController.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local entries = buildEntries()
	local scope = Scope.new(playerGui)
	local folders: { [string]: Instance? } = {}
	local candidates: { Entry } = {}
	local resident: { Entry } = {}
	local activities: { Entry } = {}
	local nearby: { Entry } = {}
	local anchorNames: { [string]: boolean } = { Spawn = true }
	local anchors: { [BasePart]: boolean } = {}
	local alive = true
	local queued = false
	for _, entry in entries do
		table.insert(if entry.resident then resident else activities, entry)
		anchorNames[entry.child or entry.name] = true
	end
	scope.onDestroy(function()
		alive = false
		for _, entry in entries do
			unmount(entry)
		end
		AchievementsBoard.clearFallback()
	end)
	local function folder(name: string): Instance?
		local found = folders[name]
		if not found then
			found = WorldContext.folder(name)
			folders[name] = found
		end
		return found
	end
	local function syncAnchors()
		table.clear(folders)
		table.clear(nearby)
		local state = StateController.get()
		for _, entry in resident do
			local anchor = target(entry, folder(entry.folder))
			if entry.anchor ~= anchor then
				if entry.anchor then
					anchors[entry.anchor] = nil
				end
				unmount(entry)
				entry.anchor = anchor
				entry.retryAt = 0
				if anchor then
					anchors[anchor] = true
					local view = entry.build(anchor)
					entry.view = view
					if view.gui:IsA("SurfaceGui") then
						view.gui.ZOffset = 2
					end
					view.gui.Enabled = view.draw == nil or state ~= nil
					render(entry, state)
					view.gui.Parent = anchor
				end
			end
			local view = entry.view
			if view and (view.interactive or view.tick) then
				table.insert(nearby, entry)
			end
		end
	end
	local function boardChanged(instance: Instance)
		if queued or not instance:IsA("BasePart") or not anchorNames[instance.Name] then
			return
		end
		local world = workspace:FindFirstChild("World")
		if not anchors[instance] and (not world or not instance:IsDescendantOf(world)) then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if alive then
				syncAnchors()
			end
		end)
	end
	scope.add(workspace.DescendantAdded:Connect(boardChanged))
	scope.add(workspace.DescendantRemoving:Connect(boardChanged))
	scope.state(function(state)
		for _, entry in resident do
			render(entry, state)
		end
	end)
	syncAnchors()
	Budget.observe(playerGui, player)
	local elapsed = 0
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < Budget.REFRESH then
			return
		end
		elapsed = 0
		local state = StateController.get()
		local position = WorldContext.position(player)
		local now = os.clock()
		table.clear(folders)
		table.clear(candidates)
		for _, entry in nearby do
			local anchor, view = entry.anchor, entry.view
			if not anchor or not view then
				continue
			end
			local distance = if position then (position - anchor.Position).Magnitude else math.huge
			local near = distance <= Budget.INTERACTION_RANGE
			entry.distance = distance
			if view.interactive then
				if not near and view.gui.Parent == playerGui then
					Budget.park(view.gui, anchor)
				elseif near and view.gui.Parent == anchor and state and now >= entry.retryAt then
					table.insert(candidates, entry)
				end
			end
			if view.motion then
				view.motion(
					view.gui.Parent == playerGui
						and state ~= nil
						and not state.data.settings.reducedEffects
				)
			end
			local tick = view.tick
			if tick and state then
				tick(state, distance <= Budget.ENABLE_RANGE)
			end
		end
		for _, entry in activities do
			local anchor = target(entry, folder(entry.folder))
			local distance = if position and anchor
				then (position - anchor.Position).Magnitude
				else math.huge
			local hidden = state and entry.hidden and entry.hidden(state)
			if anchor ~= entry.anchor then
				unmount(entry)
				entry.anchor = anchor
				entry.retryAt = 0
			end
			entry.distance = distance
			if
				entry.view
				and (
					distance > Budget.DESTROY_RANGE
					or hidden
					or entry.view.gui.Parent ~= playerGui
				)
			then
				unmount(entry)
			end
			local near = distance <= Budget.ENABLE_RANGE
			local view = entry.view
			if view then
				view.gui.Enabled = near
				if near then
					render(entry, state)
				end
			elseif near and state and not hidden and now >= entry.retryAt then
				table.insert(candidates, entry)
			end
		end
		if not state or not position then
			return
		end
		table.sort(candidates, nearer)
		for _, entry in candidates do
			local anchor = entry.anchor
			if anchor then
				local view = entry.view or entry.build(anchor)
				if Budget.attach(view.gui, playerGui, anchor, position, entry.resident) then
					entry.view = view
					render(entry, state)
					if view.motion then
						view.motion(not state.data.settings.reducedEffects)
					end
				else
					if not entry.resident then
						view.gui:Destroy()
					end
					entry.retryAt = now + 1
				end
			end
		end
	end))
end

return BoardsController
