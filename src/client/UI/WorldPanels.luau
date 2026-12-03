--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)
local Panel = require(script.Parent.Components.Panel)
local WorldTrim = require(script.Parent.WorldTrim)
local BoardViews = require(script.Parent.BoardViews)
local AltarPanels = require(script.Parent.AltarPanels)
local RequirementView = require(script.Parent.RequirementView)
local Milestone = require(script.Parent.Milestone)
local WorldContext = require(script.Parent.WorldContext)
local AltarPanelLayout = require(script.Parent.AltarPanelLayout)

type Draw = (Types.ClientState) -> ()
export type View = { gui: LayerCollector, draw: Draw?, motion: ((boolean) -> ())?, live: boolean? }

local WorldPanels = {}

function WorldPanels.surface(name: string, anchor: BasePart): SurfaceGui
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Essence_" .. name
	surface.Adornee = anchor
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 44
	surface.Active = false
	surface.ResetOnSpawn = false
	surface.LightInfluence = 0
	surface.Brightness = 1.22
	surface.MaxDistance = 300
	surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return surface
end

function WorldPanels.board(adornee: BasePart, name: string, spec: BoardViews.BoardSpec): View
	local surface = WorldPanels.surface(name, adornee)
	local panel = Panel.new(
		surface,
		UDim2.fromScale(0.984, 0.98),
		UDim2.fromScale(0.008, 0.005),
		spec.name,
		spec.accent,
		nil,
		true
	)
	local motion = if spec.static then nil else WorldTrim.mount(panel.root, spec.accent)
	local originalQuery = adornee.CanQuery
	if not spec.static then
		adornee.CanQuery = true
		surface.Active = true
		Scope.new(surface).onDestroy(function()
			if adornee.Parent then
				adornee.CanQuery = originalQuery
			end
		end)
	end
	local display = Gui.frame(panel.body, "Display", UDim2.fromScale(1, 1))
	local draw = spec.build(display)
	local zone = spec.zone
	if not zone then
		return { gui = surface, draw = draw, motion = motion, live = spec.live }
	end
	local def = Theme.zones[zone]
	local box =
		Gui.frame(panel.body, "Locked", UDim2.fromScale(0.96, 0.73), UDim2.fromScale(0.02, 0.13))
	local requirement = RequirementView.new(box, def.requirement, def.accent, true)
	return {
		gui = surface,
		motion = motion,
		live = spec.live,
		draw = function(state)
			local open = state.data.zones[zone] == true
			display.Visible = open
			box.Visible = not open
			if open then
				draw(state)
			else
				requirement(state)
			end
		end,
	}
end

function WorldPanels.boardPlate(anchor: BasePart, id: string, spec: BoardViews.BoardSpec): View
	local surface = WorldPanels.surface("Plate_" .. id, anchor)
	surface.PixelsPerStud = 28
	local plate =
		Gui.frame(surface, "Plate", UDim2.fromScale(0.96, 0.94), UDim2.fromScale(0.02, 0.03))
	plate.BackgroundColor3 = Theme.ink:Lerp(spec.accent, 0.12)
	Gui.corner(plate, 14)
	Gui.stroke(plate, spec.accent, 3, 0.15)
	local title = Gui.text(
		plate,
		spec.name,
		UDim2.fromScale(0.91, 0.45),
		UDim2.fromScale(0.045, 0.12),
		166,
		true
	)
	title.TextColor3 = Theme.readable(spec.accent)
	local summary = spec.summary
	local status = Gui.text(
		plate,
		if type(summary) == "string" then summary else "Approach to see progress",
		UDim2.fromScale(0.91, 0.23),
		UDim2.fromScale(0.045, 0.61),
		84,
		true
	)
	status.TextWrapped = false
	status.TextScaled = true
	local zone = if spec.zone then Theme.zones[spec.zone] else nil
	return {
		gui = surface,
		draw = function(state)
			local line = if zone
					and zone.requirement.kind ~= "free"
					and not state.data.zones[zone.id]
				then Milestone.label(zone.requirement)
				elseif type(summary) == "function" then summary(state)
				else summary
			if line ~= status.Text then
				status.Text = line
			end
		end,
	}
end

local ALTAR_BOARD_RANGE = 90
local function nearbyBoard(board: BasePart, anchor: BasePart): boolean
	return (board.Position - anchor.Position).Magnitude <= ALTAR_BOARD_RANGE
end

local function altarFrames(anchor: BasePart): (CFrame, CFrame)
	local boards: { AltarPanelLayout.Bounds } = {}
	for _, folderName in { "Boards", "InfoBoards" } do
		local folder = WorldContext.folder(folderName)
		if folder then
			for _, board in folder:GetChildren() do
				if board:IsA("BasePart") and nearbyBoard(board, anchor) then
					table.insert(boards, { frame = board.CFrame, size = board.Size })
				end
			end
		end
	end
	local radius = anchor:GetAttribute("Radius")
	return AltarPanelLayout.place(
		anchor.CFrame,
		if typeof(radius) == "number" then radius else math.max(anchor.Size.X, anchor.Size.Z) * 0.5,
		boards
	)
end

function WorldPanels.altar(anchor: BasePart, altar: Types.RuneAltarDef, right: boolean): View
	local sign = Instance.new("Part")
	sign.Name = if right then "LocalMilestonesPanel" else "LocalStatsPanel"
	sign.Size = AltarPanelLayout.SIZE
	sign.Transparency = 1
	sign.Anchored = true
	sign.CanCollide = false
	sign.CanTouch = false
	sign.CanQuery = false
	sign.CastShadow = false
	local function place()
		local leftFrame, rightFrame = altarFrames(anchor)
		sign.CFrame = if right then rightFrame else leftFrame
	end
	place()
	sign.Parent = anchor
	local surface =
		WorldPanels.surface(altar.id .. (if right then "_Milestones" else "_Stats"), sign)
	local scope = Scope.new(surface)
	local queued = false
	local function boardChanged(board: Instance)
		if queued or not board:IsA("BasePart") or not nearbyBoard(board, anchor) then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if surface.Parent then
				place()
			end
		end)
	end
	for _, folderName in { "Boards", "InfoBoards" } do
		local folder = WorldContext.folder(folderName)
		if folder then
			scope.add(folder.ChildAdded:Connect(boardChanged))
			scope.add(folder.ChildRemoved:Connect(boardChanged))
		end
	end
	scope.onDestroy(function()
		sign:Destroy()
	end)
	return { gui = surface, draw = AltarPanels.new(surface, altar, right) }
end

function WorldPanels.requirement(anchor: BasePart, zone: Types.ZoneDef, activity: string?): View
	local layer: LayerCollector
	if activity then
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "Essence_Requirement_" .. zone.id
		billboard.Adornee = anchor
		billboard.ResetOnSpawn = false
		billboard.Size = UDim2.fromScale(12, 5.4)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
		billboard.MaxDistance = 300
		layer = billboard
	else
		layer = WorldPanels.surface(zone.id, anchor)
	end
	local frame = Gui.tintedSlab(
		layer,
		"ActivityRequirement",
		UDim2.fromScale(0.974, 0.954),
		UDim2.fromScale(0.013, 0.02),
		zone.accent,
		true
	)
	local title = Gui.left(
		Gui.text(
			frame,
			activity or zone.name,
			UDim2.fromScale(0.92, 0.24),
			UDim2.fromScale(0.04, 0.045),
			if activity then 35 else 72,
			true
		)
	)
	title.TextColor3 = Theme.readable(zone.accent)
	if not activity then
		Gui.left(
			Gui.text(
				frame,
				zone.description,
				UDim2.fromScale(0.92, 0.18),
				UDim2.fromScale(0.04, 0.29),
				48
			)
		)
	end
	local body =
		Gui.frame(frame, "Progress", UDim2.fromScale(0.92, 0.47), UDim2.fromScale(0.04, 0.49))
	local locked = Gui.frame(body, "Locked", UDim2.fromScale(1, 1))
	local update = RequirementView.new(locked, zone.requirement, zone.accent, activity == nil)
	local open = Gui.text(
		body,
		"ACTIVITY OPEN",
		UDim2.fromScale(0.96, 0.86),
		UDim2.fromScale(0.02, 0.02),
		if activity then 30 else 70,
		true
	)
	open.TextColor3 = Theme.success
	return {
		gui = layer,
		draw = function(state)
			local unlocked = zone.requirement.kind == "free" or state.data.zones[zone.id] == true
			frame.Visible = not activity or not unlocked
			open.Visible = unlocked
			locked.Visible = not unlocked
			if not unlocked then
				update(state)
			end
		end,
	}
end

return WorldPanels
