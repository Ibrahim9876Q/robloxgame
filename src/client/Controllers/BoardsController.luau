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
local WorldContext = require(UI.WorldContext)
local WorldPanels = require(UI.WorldPanels)
local Budget = require(UI.WorldGuiBudget)
local StateController = require(script.Parent.StateController)

type Entry = {
	folder: string,
	name: string,
	child: string?,
	build: (BasePart) -> WorldPanels.View,
	board: BoardViews.BoardSpec?,
	hidden: ((Types.ClientState) -> boolean)?,
	anchor: BasePart?,
	view: WorldPanels.View?,
	plate: WorldPanels.View?,
	lastState: Types.ClientState?,
	lastPlateState: Types.ClientState?,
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
		hidden: ((Types.ClientState) -> boolean)?,
		board: BoardViews.BoardSpec?
	)
		table.insert(entries, {
			folder = folder,
			name = name,
			child = child,
			build = build,
			board = board,
			hidden = hidden,
			anchor = nil,
			view = nil,
			plate = nil,
			lastState = nil,
			lastPlateState = nil,
			distance = math.huge,
			retryAt = 0,
		})
	end
	for id, spec in BoardViews do
		add("Boards", id, nil, function(anchor)
			return WorldPanels.board(anchor, id, spec)
		end, nil, spec)
	end
	for id, info in InfoText do
		add("InfoBoards", id, nil, function(anchor)
			local surface = WorldPanels.surface("Info_" .. id, anchor)
			InfoBoard.new(surface, info)
			return { gui = surface }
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
			return WorldPanels.requirement(anchor, zone)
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
			return WorldPanels.requirement(anchor, zone, activity.title)
		end, function(state)
			return state.data.zones[zone.id] == true
		end)
	end
	return entries
end

local function removeDetail(entry: Entry)
	local view = entry.view
	if view then
		entry.view = nil
		Budget.detach(view.gui)
	end
	entry.lastState = nil
end

local function removePlate(entry: Entry)
	local plate = entry.plate
	if plate then
		entry.plate = nil
		Budget.detach(plate.gui)
	end
	entry.lastPlateState = nil
end

local function reconcilePlate(
	entry: Entry,
	playerGui: PlayerGui,
	position: Vector3?,
	state: Types.ClientState?
)
	local spec, anchor = entry.board, entry.anchor
	if not spec or not anchor or not position or entry.distance > Budget.BOARD_RANGE then
		removePlate(entry)
		return
	end
	if entry.plate and entry.plate.gui.Parent ~= playerGui then
		removePlate(entry)
	end
	local existing = entry.plate
	local plate = existing or WorldPanels.boardPlate(anchor, entry.name, spec)
	if not existing then
		if not Budget.attach(plate.gui, playerGui, anchor, position, true) then
			plate.gui:Destroy()
			return
		end
		entry.plate = plate
	end
	local view = entry.view
	plate.gui.Enabled = not view or view.gui.Parent ~= playerGui
	local draw = plate.draw
	if plate.gui.Enabled and draw and state and entry.lastPlateState ~= state then
		draw(state)
		entry.lastPlateState = state
	end
end

local function showDetail(entry: Entry, view: WorldPanels.View, playerGui: PlayerGui)
	entry.view = view
	local plate = entry.plate
	if not plate then
		return
	end
	plate.gui.Enabled = false
	view.gui.Destroying:Once(function()
		if
			entry.plate == plate
			and plate.gui.Parent == playerGui
			and (not entry.view or entry.view == view)
		then
			plate.gui.Enabled = true
		end
	end)
end

local function nearer(a: Entry, b: Entry): boolean
	return a.distance < b.distance
end

function BoardsController.init() end

function BoardsController.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local entries = buildEntries()
	local scope = Scope.new(playerGui)
	local folders: { [string]: Instance? } = {}
	local candidates: { Entry } = {}
	scope.onDestroy(function()
		for _, entry in entries do
			removePlate(entry)
			removeDetail(entry)
		end
	end)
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
		for _, entry in entries do
			local folder = folders[entry.folder]
			if not folder then
				folder = WorldContext.folder(entry.folder)
				folders[entry.folder] = folder
			end
			local target = if folder then folder:FindFirstChild(entry.name) else nil
			local child = entry.child
			if target and child then
				target = target:FindFirstChild(child)
			end
			local anchor = if target and target:IsA("BasePart") then target else nil
			local distance = if position and anchor
				then (position - anchor.Position).Magnitude
				else math.huge
			local hidden = state and entry.hidden and entry.hidden(state)
			if anchor ~= entry.anchor then
				removePlate(entry)
				removeDetail(entry)
				entry.anchor = anchor
				entry.retryAt = 0
			end
			entry.distance = distance
			local destroyRange = if entry.board then Budget.ENABLE_RANGE else Budget.DESTROY_RANGE
			if
				entry.view
				and (distance > destroyRange or hidden or entry.view.gui.Parent ~= playerGui)
			then
				removeDetail(entry)
			end
			if entry.board then
				reconcilePlate(entry, playerGui, position, state)
			end
			local near = anchor ~= nil and distance <= Budget.ENABLE_RANGE
			local view = entry.view
			if view then
				view.gui.Enabled = near
				if view.motion then
					view.motion(near and state ~= nil and not state.data.settings.reducedEffects)
				end
				if near and view.draw and state and (view.live or entry.lastState ~= state) then
					view.draw(state)
					entry.lastState = state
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
				local view = entry.build(anchor)
				if Budget.attach(view.gui, playerGui, anchor, position) then
					showDetail(entry, view, playerGui)
					entry.lastState = state
					if view.draw then
						view.draw(state)
					end
				else
					view.gui:Destroy()
					entry.retryAt = now + 1
				end
			end
		end
	end))
end

return BoardsController
