--!strict
-- No dedicated Teleport reference. Rows use ref 11 proportions at 1080p:
-- ~78 px tall, ~9 px gap, 1.5 px rim and 3 px corners on dark brown-black
-- tinted fill. Icon ~38 px, 18–22 px names and 14 px requirements.
-- Floor labels sit left of an ornate divider and Go uses a glossy teal action.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local Glyphs = require(script.Parent.Kit.Glyphs)
local MenuView = require(script.Parent.MenuView)
local Scope = require(script.Parent.Scope)
local Gui = require(script.Parent.Components.Gui)
local Milestone = require(script.Parent.Milestone)

local TeleportView = {}
local HALF_FADE = 0.175
local FADE = TweenInfo.new(HALF_FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local COOLDOWN = 2
local nextRequest = 0
local zoneIcons: { [string]: string } = {
	pale_hollow = "essence",
	rune_sanctum = "runes",
	aura_shrine = "titles",
	storm_spire = "energy",
	starfall_isle = "stardust",
	twilight_field = "essence",
	lunar_crater = "moonstone",
	comet_reach = "cometShards",
	rift = "aether",
	astral_field = "essence",
	solar_array = "solarFlux",
	nebula_drift = "nebulaGas",
	void_singularity = "voidMatter",
	constellation_peak = "starlight",
}

local function go(zone: Types.ZoneId, onTravel: () -> ())
	if os.clock() < nextRequest then
		return
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	local remote = Net.event("Teleport")
	if Theme.reduced() then
		nextRequest = os.clock() + COOLDOWN
		remote:FireServer(zone)
		onTravel()
		return
	end
	nextRequest = os.clock() + HALF_FADE + COOLDOWN
	local screen, veil = Gui.screen(playerGui, "EssenceTeleportFade", 80)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	veil.BackgroundColor3 = Theme.ink
	veil.Active = true
	local cover = Theme.tween(veil, FADE, { BackgroundTransparency = 0 })
	cover.Completed:Once(function(playback)
		if playback ~= Enum.PlaybackState.Completed or not screen.Parent then
			return
		end
		remote:FireServer(zone)
		onTravel()
		local uncover = Theme.tween(veil, FADE, { BackgroundTransparency = 1 })
		uncover.Completed:Once(function()
			screen:Destroy()
		end)
	end)
end

function TeleportView.new(parent: Frame, onTravel: () -> ()): (Types.ClientState) -> ()
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	Gui.padding(scroll, 5, 5)
	local list = Gui.list(scroll, 8)
	local headings: { Frame } = {}
	local rows: { Frame } = {}
	local refresh: { (Types.PlayerData) -> () } = {}
	local buttons: { Controls.Action } = {}
	for floor = 1, 3 do
		local floorOrder = floor * 100
		local heading = Gui.frame(scroll, "Floor", UDim2.new(1, -9, 0, 29), UDim2.fromScale(0, 0))
		heading.LayoutOrder = floorOrder
		table.insert(headings, heading)
		Kit.text(heading, "FLOOR " .. tostring(floor), {
			size = UDim2.fromScale(0.22, 1),
			position = UDim2.fromScale(0.01, 0),
			colors = { Color3.fromRGB(184, 255, 243), Kit.colors.teleport },
			align = Enum.TextXAlignment.Left,
			textSize = 23,
		})
		Kit.divider(heading, {
			width = UDim.new(0.735, 0),
			position = UDim2.fromScale(0.608, 0.55),
			color = Kit.colors.teleport:Lerp(Theme.ink, 0.57),
		})
		for _, zone in Config.Zones do
			if zone.floor ~= floor then
				continue
			end
			local row = Kit.panel(scroll, {
				size = UDim2.new(1, -9, 0, 78),
				position = UDim2.fromScale(0, 0),
				border = zone.accent:Lerp(Theme.ink, 0.49),
				fill = Color3.fromRGB(12, 10, 14):Lerp(zone.accent, 0.07),
			})
			row.Name = zone.id
			row.LayoutOrder = floorOrder + zone.order
			table.insert(rows, row)
			Glyphs.draw(
				row,
				zoneIcons[zone.id],
				UDim2.fromScale(0.09, 0.61),
				UDim2.fromScale(0.026, 0.195),
				Theme.readable(zone.accent)
			)
			Kit.text(row, zone.name, {
				size = UDim2.fromScale(0.64, 0.33),
				position = UDim2.fromScale(0.145, 0.06),
				colors = { Theme.readable(zone.accent), zone.accent },
				textSize = 23,
				align = Enum.TextXAlignment.Left,
			})
			local description = Kit.text(row, zone.description, {
				size = UDim2.fromScale(0.64, 0.27),
				position = UDim2.fromScale(0.145, 0.39),
				textSize = 16,
				align = Enum.TextXAlignment.Left,
			})
			description.FontFace = Kit.font("Bold")
			local requirement = Kit.text(row, Milestone.label(zone.requirement), {
				size = UDim2.fromScale(0.64, 0.23),
				position = UDim2.fromScale(0.145, 0.71),
				colors = { Theme.readable(zone.accent), zone.accent },
				textSize = 14,
				align = Enum.TextXAlignment.Left,
			})
			table.insert(refresh, function(data)
				local _, _, met = Milestone.read(data, zone.requirement)
				requirement.Visible = not met
			end)
			table.insert(
				buttons,
				Controls.action(
					row,
					"GO",
					UDim2.fromScale(0.16, 0.48),
					UDim2.fromScale(0.815, 0.26),
					zone.accent,
					function()
						go(zone.id, onTravel)
					end
				)
			)
		end
	end
	local scope = Scope.new(parent)
	local function resize()
		local factor = math.clamp(parent.AbsoluteSize.Y / 450, 0.53, 1.2)
		list.Padding = UDim.new(0, math.round(9 * factor))
		for _, row in rows do
			row.Size = UDim2.new(1, -9, 0, math.round(78 * factor))
		end
		for _, row in headings do
			row.Size = UDim2.new(1, -9, 0, math.round(29 * factor))
		end
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	local function controls()
		local enabled = os.clock() >= nextRequest
		for _, button in buttons do
			button.setEnabled(enabled)
		end
	end
	local elapsed = 0
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed >= 0.2 then
			elapsed = 0
			controls()
		end
	end))
	controls()
	return function(state)
		for _, draw in refresh do
			draw(state.data)
		end
	end
end

local menu = MenuView.new("Teleport", "teleport", Kit.colors.teleport, TeleportView.new)
TeleportView.open = menu.open
TeleportView.close = menu.close

return TeleportView
