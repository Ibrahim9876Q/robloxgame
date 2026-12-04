--!strict
-- Altar ref 15 at 1920x1080: the floating odds appear between the ~360x386 px
-- side panels, centered over the pad. The transparent chance list occupies
-- about ~155x181 px at the reference distance. See AltarPanels for panel styling.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)
local Panel = require(script.Parent.Components.Panel)
local WorldTrim = require(script.Parent.WorldTrim)
local BoardViews = require(script.Parent.BoardViews)
local BoardPlates = require(script.Parent.BoardPlates)
local AltarPanels = require(script.Parent.AltarPanels)
local AltarPanelChances = require(script.Parent.AltarPanelChances)
local AltarPanelAnchors = require(script.Parent.AltarPanelAnchors)
local RequirementView = require(script.Parent.RequirementView)
local Milestone = require(script.Parent.Milestone)
local WorldContext = require(script.Parent.WorldContext)
local AltarPanelLayout = require(script.Parent.AltarPanelLayout)
local Budget = require(script.Parent.WorldGuiBudget)
local WayfindingBoard = require(script.Parent.WayfindingBoard)

type Draw = (Types.ClientState) -> ()
export type View = {
	gui: LayerCollector,
	draw: Draw?,
	motion: ((boolean) -> ())?,
	tick: ((Types.ClientState, boolean) -> ())?,
	interactive: boolean?,
}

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
	surface.MaxDistance = 0
	surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return surface
end

local function boardPanel(surface: SurfaceGui, spec: BoardViews.BoardSpec): Panel.Panel
	return Panel.new(
		surface,
		UDim2.fromScale(0.984, 0.98),
		UDim2.fromScale(0.008, 0.005),
		spec.name,
		spec.accent,
		nil,
		true
	)
end

function WorldPanels.board(adornee: BasePart, name: string, spec: BoardViews.BoardSpec): View
	local surface = WorldPanels.surface(name, adornee)
	local panel = boardPanel(surface, spec)
	local motion = if spec.static then nil else WorldTrim.mount(panel.root, spec.accent)
	local display = Gui.frame(panel.body, "Display", UDim2.fromScale(1, 1))
	local draw = spec.build(display)
	local zone = if spec.zone then Theme.zones[spec.zone] else nil
	local hint = spec.unlockHint
	local unlock = spec.unlocked
	local requiresZone = zone ~= nil and zone.requirement.kind ~= "free"
	local zoneReason = if requiresZone and zone then Milestone.label(zone.requirement) else nil
	local lockReason = zoneReason or hint
	local lockPanel = if lockReason then boardPanel(surface, spec) else nil
	local requirement: TextLabel? = nil
	if lockPanel and lockReason then
		local _, label = BoardPlates.locked(lockPanel.body, lockReason)
		requirement = label
	end
	local lastState: Types.ClientState? = nil
	local open = true
	local lastZoneOpen: boolean? = nil
	local view: View = {
		gui = surface,
		interactive = not spec.static,
		motion = if motion
			then function(active)
				motion(active and open)
			end
			else nil,
	}
	view.draw = function(state)
		local zoneOpen = not zone or WayfindingBoard.isOpen(zone, state)
		open = zoneOpen and (not unlock or unlock(state))
		panel.root.Visible = open
		if lockPanel then
			lockPanel.root.Visible = not open
		end
		if hint and zoneReason and requirement and lastZoneOpen ~= zoneOpen then
			requirement.Text = if zoneOpen then hint else zoneReason
			lastZoneOpen = zoneOpen
		end
		lastState = state
		if open then
			draw(state)
		end
	end
	if spec.live then
		view.tick = function(state, near)
			if near and open and lastState == state then
				draw(state)
			end
		end
	end
	return view
end

local function chanceList(
	panel: Frame,
	anchor: BasePart,
	altar: Types.RuneAltarDef,
	scope: Scope.Scope
): (Types.ClientState, boolean) -> ()
	local billboard: BillboardGui? = nil
	local refresh: Draw? = nil
	local lastState: Types.ClientState? = nil
	local nextAttempt = 0
	local unlocked = false
	local near = false
	local crystal = AltarPanelAnchors.watchCrystal(anchor, altar.name, scope)
	local function syncVisibility()
		local mounted = billboard
		local showOdds = near and mounted ~= nil and mounted.Parent ~= nil
		local offset = crystal(near and (showOdds or (not unlocked and panel.Visible)))
		if mounted and mounted.Parent then
			mounted.Enabled = showOdds
			mounted.StudsOffsetWorldSpace = offset
		end
	end
	local function remove()
		local mounted = billboard
		billboard, refresh, lastState = nil, nil, nil
		if mounted and mounted.Parent then
			Budget.detach(mounted)
		end
	end
	scope.onDestroy(remove)
	scope.add(panel:GetPropertyChangedSignal("Visible"):Connect(syncVisibility))
	return function(state, nearby)
		if not nearby then
			if near then
				near = false
				remove()
				syncVisibility()
			end
			return
		end
		near = true
		unlocked = Formulas.altarUnlocked(state.data, altar.id)
		if not unlocked then
			remove()
			syncVisibility()
			return
		end
		if not billboard or not billboard.Parent then
			local now = os.clock()
			local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			local position = WorldContext.position(Players.LocalPlayer)
			if now < nextAttempt or not playerGui or not position then
				syncVisibility()
				return
			end
			local list = Instance.new("BillboardGui")
			list.Name = "Essence_" .. altar.id .. "_Chances"
			list.Adornee = anchor
			list.Size = AltarPanelAnchors.ODDS_SIZE
			list.AlwaysOnTop = false
			list.LightInfluence = 0
			list.MaxDistance = Budget.ENABLE_RANGE
			list.ResetOnSpawn = false
			local draw = AltarPanelChances.new(list, altar)
			nextAttempt = now + 1
			if not Budget.attach(list, playerGui, anchor, position) then
				list:Destroy()
				syncVisibility()
				return
			end
			billboard, refresh, lastState = list, draw, nil
		end
		syncVisibility()
		local draw = refresh
		if draw and lastState ~= state then
			lastState = state
			draw(state)
		end
	end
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
	local surface =
		WorldPanels.surface(altar.id .. (if right then "_Milestones" else "_Stats"), sign)
	local scope = Scope.new(surface)
	local content = Gui.frame(surface, "PlacedPanel", UDim2.fromScale(1, 1))
	AltarPanelAnchors.placePanel(anchor, sign, content, right, scope)
	sign.Parent = anchor
	scope.onDestroy(function()
		sign:Destroy()
	end)
	local draw = AltarPanels.new(content, altar, right)
	if right then
		return { gui = surface, draw = draw }
	end
	local drawChances = chanceList(content, anchor, altar, scope)
	local lastState: Types.ClientState? = nil
	scope.add(Players.LocalPlayer:GetAttributeChangedSignal("RuneCloneBonus"):Connect(function()
		lastState = nil
	end))
	return {
		gui = surface,
		draw = function(state)
			if lastState ~= state then
				lastState = state
				draw(state)
			end
		end,
		tick = function(state, near)
			if near and lastState ~= state then
				lastState = state
				draw(state)
			end
			drawChances(state, near)
		end,
	}
end

function WorldPanels.activityRequirement(
	anchor: BasePart,
	zone: Types.ZoneDef,
	activity: string
): View
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Essence_Requirement_" .. zone.id
	billboard.Adornee = anchor
	billboard.ResetOnSpawn = false
	billboard.Size = UDim2.fromScale(12, 5.4)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	billboard.MaxDistance = 300
	local frame = Gui.tintedSlab(
		billboard,
		"ActivityRequirement",
		UDim2.fromScale(0.974, 0.954),
		UDim2.fromScale(0.013, 0.02),
		zone.accent,
		true
	)
	local title = Gui.left(
		Gui.text(
			frame,
			activity,
			UDim2.fromScale(0.92, 0.24),
			UDim2.fromScale(0.04, 0.045),
			35,
			true
		)
	)
	title.TextColor3 = Theme.readable(zone.accent)
	local body =
		Gui.frame(frame, "Progress", UDim2.fromScale(0.92, 0.47), UDim2.fromScale(0.04, 0.49))
	local update = RequirementView.new(body, zone.requirement, zone.accent)
	return {
		gui = billboard,
		draw = function(state)
			update(state)
		end,
	}
end

return WorldPanels
