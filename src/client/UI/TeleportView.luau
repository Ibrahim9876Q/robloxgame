--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local FloorAccess = require(Shared.FloorAccess)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local MenuView = require(script.Parent.MenuView)
local Scope = require(script.Parent.Scope)
local Gui = require(script.Parent.Components.Gui)
local Budget = require(script.Parent.WorldGuiBudget)
local StateController = require(script.Parent.Parent.Controllers.StateController)

type FloorHeading = { action: Controls.Action, disclosure: TextLabel }
local HALF_FADE = 0.175
local FADE = TweenInfo.new(HALF_FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local COOLDOWN = 2
local nextRequest = 0
local zonesByFloor: { { Types.ZoneDef } } = { {}, {}, {} }
for _, zone in Config.Zones do
	table.insert(zonesByFloor[zone.floor], zone)
end
for _, zones in zonesByFloor do
	table.sort(zones, function(a, b)
		return a.order < b.order
	end)
end

local function canTravel(state: Types.ClientState, zone: Types.ZoneDef): boolean
	return FloorAccess.lockedFloor(state.data.zones, zone.floor) == nil
		and state.data.zones[zone.id] == true
end

local function go(zone: Types.ZoneDef, onTravel: () -> ())
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui or os.clock() < nextRequest then
		return
	end
	local function request()
		local state = StateController.get()
		if state and canTravel(state, zone) then
			Net.event("Teleport"):FireServer(zone.id)
			onTravel()
		end
	end
	local reduced = Theme.reduced()
	nextRequest = os.clock() + COOLDOWN + (if reduced then 0 else HALF_FADE)
	if reduced then
		request()
		return
	end
	local screen, veil = Gui.screen(playerGui, "EssenceTeleportFade", 80)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	veil.BackgroundColor3 = Theme.ink
	veil.Active = true
	Theme.tween(veil, FADE, { BackgroundTransparency = 0 }).Completed:Once(function(playback)
		if playback ~= Enum.PlaybackState.Completed or not screen.Parent then
			return
		end
		request()
		Theme.tween(veil, FADE, { BackgroundTransparency = 1 }).Completed:Once(function()
			screen:Destroy()
		end)
	end)
end

local function build(parent: Frame, onTravel: () -> ()): (Types.ClientState) -> ()
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	Gui.padding(scroll, 5, 5)
	local list = Gui.list(scroll, 8)
	local scope = Scope.new(parent)
	local headings: { FloorHeading } = {}
	local rows: { Frame } = {}
	local displayed: { [Types.ZoneId]: boolean } = {}
	local selected: number? = nil
	local rowHeight = 0
	local accent = Kit.colors.teleport
	local function resize()
		rowHeight = math.clamp(math.round(parent.AbsoluteSize.Y * 0.19), 35, 74)
		list.Padding = UDim.new(0, math.round(rowHeight * 0.13))
		for _, heading in headings do
			heading.action.root.Size = UDim2.new(1, 0, 0, rowHeight)
		end
		for _, row in rows do
			row.Size = UDim2.new(0.96, 0, 0, rowHeight)
		end
	end

	local function render(state: Types.ClientState)
		if selected and FloorAccess.lockedFloor(state.data.zones, selected) then
			selected = nil
		end
		for floor, heading in headings do
			local unlocked = FloorAccess.lockedFloor(state.data.zones, floor) == nil
			heading.action.label.Text = "Floor " .. floor .. (if unlocked then "" else " ?")
			heading.action.setEnabled(unlocked)
			heading.action.setColor(if selected == floor then Theme.readable(accent) else accent)
			heading.disclosure.Visible = unlocked
			heading.disclosure.Text = if selected == floor then "-" else "+"
		end
		local floor = selected
		local changed = false
		for _, zones in zonesByFloor do
			for _, zone in zones do
				local shown = floor == zone.floor and canTravel(state, zone)
				if shown ~= (displayed[zone.id] == true) then
					displayed[zone.id] = shown
					changed = true
				end
			end
		end
		if not changed then
			return
		end
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
		if floor then
			for index, zone in zonesByFloor[floor] do
				if not displayed[zone.id] then
					continue
				end
				local row = Kit.panel(scroll, {
					size = UDim2.new(0.96, 0, 0, rowHeight),
					position = UDim2.fromScale(0, 0),
					border = zone.accent,
					fill = Theme.ink:Lerp(zone.accent, 0.10),
				})
				row.Name = zone.id
				row.LayoutOrder = floor * 100 + index
				table.insert(rows, row)
				Kit.text(row, zone.name, {
					size = UDim2.fromScale(0.67, 0.76),
					position = UDim2.fromScale(0.04, 0.12),
					colors = { Theme.readable(zone.accent), zone.accent },
					textSize = 23,
					align = Enum.TextXAlignment.Left,
				})
				Controls.action(
					row,
					"GO",
					UDim2.fromScale(0.22, 0.76),
					UDim2.fromScale(0.75, 0.12),
					zone.accent,
					function()
						go(zone, onTravel)
					end,
					19
				)
			end
		end
		local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
		if playerGui then
			Budget.fit(playerGui, Players.LocalPlayer)
		end
	end

	for floor in zonesByFloor do
		local heading = Controls.action(
			scroll,
			"Floor " .. floor .. " ?",
			UDim2.new(1, 0, 0, rowHeight),
			UDim2.fromScale(0, 0),
			accent,
			function()
				local state = StateController.get()
				if state then
					selected = if selected == floor then nil else floor
					render(state)
				end
			end,
			25
		)
		heading.root.Name = "Floor" .. floor
		heading.root.LayoutOrder = floor * 100
		heading.setEnabled(false)
		local disclosure = Kit.text(heading.root, "+", {
			size = UDim2.fromScale(0.12, 0.7),
			position = UDim2.fromScale(0.86, 0.15),
			textSize = 23,
		})
		disclosure.Visible = false
		headings[floor] = { action = heading, disclosure = disclosure }
	end
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	return render
end

return MenuView.new("Teleport", "teleport", Kit.colors.teleport, build)
