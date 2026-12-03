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
local AltarPanels = require(script.Parent.AltarPanels)
local AltarPanelChances = require(script.Parent.AltarPanelChances)
local AltarPanelAnchors = require(script.Parent.AltarPanelAnchors)
local RequirementView = require(script.Parent.RequirementView)
local Milestone = require(script.Parent.Milestone)
local WorldContext = require(script.Parent.WorldContext)
local AltarPanelLayout = require(script.Parent.AltarPanelLayout)
local Budget = require(script.Parent.WorldGuiBudget)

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

local function chanceList(
	owner: SurfaceGui,
	panel: Frame,
	anchor: BasePart,
	altar: Types.RuneAltarDef,
	scope: Scope.Scope
): Draw
	local billboard: BillboardGui? = nil
	local refresh: Draw? = nil
	local lastState: Types.ClientState? = nil
	local nextAttempt = 0
	local unlocked = false
	local crystal = AltarPanelAnchors.watchCrystal(anchor, altar.name, scope)
	local function syncVisibility()
		local mounted = billboard
		local showOdds = owner.Enabled and mounted ~= nil and mounted.Parent ~= nil
		local offset = crystal(owner.Enabled and (showOdds or (not unlocked and panel.Visible)))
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
	scope.add(owner:GetPropertyChangedSignal("Enabled"):Connect(syncVisibility))
	scope.add(panel:GetPropertyChangedSignal("Visible"):Connect(syncVisibility))
	return function(state)
		unlocked = Formulas.altarUnlocked(state.data, altar.id)
		if not unlocked then
			remove()
			syncVisibility()
			return
		end
		if not billboard or not billboard.Parent then
			local now = os.clock()
			local playerGui = owner:FindFirstAncestorWhichIsA("PlayerGui")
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
			list.MaxDistance = owner.MaxDistance
			list.Enabled = owner.Enabled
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
	local drawChances = chanceList(surface, content, anchor, altar, scope)
	local lastState: Types.ClientState? = nil
	scope.add(Players.LocalPlayer:GetAttributeChangedSignal("RuneCloneBonus"):Connect(function()
		lastState = nil
	end))
	return {
		gui = surface,
		live = true,
		draw = function(state)
			if lastState ~= state then
				lastState = state
				draw(state)
			end
			drawChances(state)
		end,
	}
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
