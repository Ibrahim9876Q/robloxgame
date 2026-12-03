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

function WorldPanels.altar(anchor: BasePart, altar: Types.RuneAltarDef, right: boolean): View
	local sign = Instance.new("Part")
	sign.Name = if right then "LocalMilestonesPanel" else "LocalStatsPanel"
	sign.Size = Vector3.new(13.5, 9.6, 0.1)
	sign.Transparency = 1
	sign.Anchored = true
	sign.CanCollide = false
	sign.CanTouch = false
	sign.CanQuery = false
	sign.CastShadow = false
	sign.CFrame = anchor.CFrame * CFrame.new(if right then 16.2 else -16.2, 6.2, -9.1)
	sign.Parent = anchor
	local surface =
		WorldPanels.surface(altar.id .. (if right then "_Milestones" else "_Stats"), sign)
	Scope.new(surface).onDestroy(function()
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
