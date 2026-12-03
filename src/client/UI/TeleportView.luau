--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Scope = require(script.Parent.Scope)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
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
	local remote = Net.event("Teleport")
	nextRequest = os.clock() + HALF_FADE + COOLDOWN
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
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
	Gui.padding(scroll, 8, 8)
	Gui.list(scroll, 8)
	local refresh: { (Types.PlayerData) -> () } = {}
	local buttons: { Button.Button } = {}
	for floor = 1, 3 do
		local floorOrder = floor * 100
		local heading = Gui.left(
			Gui.text(
				scroll,
				string.format("FLOOR %d", floor),
				UDim2.new(1, -10, 0, 28),
				UDim2.fromScale(0, 0),
				22,
				true
			)
		)
		heading.TextColor3 = Theme.readable(Color3.fromRGB(91, 169, 255))
		heading.LayoutOrder = floorOrder
		for _, zone in Config.Zones do
			if zone.floor ~= floor then
				continue
			end
			local row = Gui.frame(scroll, zone.id, UDim2.new(1, -10, 0, 82))
			row.BackgroundColor3 = Theme.text
			Gui.corner(row, 12)
			Gui.gradient(row, zone.accent:Lerp(Theme.raised, 0.71), Theme.ink, 16)
			Gui.stroke(row, zone.accent, 1.5, 0.4)
			row.LayoutOrder = floorOrder + zone.order
			Icons.new(
				row,
				zoneIcons[zone.id],
				UDim2.fromScale(0.106, 0.53),
				UDim2.fromScale(0.023, 0.24),
				Theme.readable(zone.accent)
			)
			local name = Gui.left(
				Gui.text(
					row,
					zone.name,
					UDim2.fromScale(0.64, 0.29),
					UDim2.fromScale(0.151, 0.1),
					22,
					true
				)
			)
			name.TextColor3 = Theme.readable(zone.accent)
			local description = Gui.left(
				Gui.text(
					row,
					zone.description,
					UDim2.fromScale(0.64, 0.27),
					UDim2.fromScale(0.151, 0.39),
					15
				)
			)
			description.TextWrapped = false
			description.TextScaled = true
			local lock = Gui.left(
				Gui.text(
					row,
					Milestone.label(zone.requirement),
					UDim2.fromScale(0.64, 0.22),
					UDim2.fromScale(0.151, 0.69),
					14,
					true
				)
			)
			lock.TextColor3 = Theme.readable(zone.accent)
			table.insert(refresh, function(data)
				local _, _, met = Milestone.read(data, zone.requirement)
				lock.Visible = not met
			end)
			table.insert(
				buttons,
				Button.new(
					row,
					"GO",
					UDim2.fromScale(0.16, 0.57),
					UDim2.fromScale(0.815, 0.20),
					zone.accent,
					function()
						go(zone.id, onTravel)
					end,
					21
				)
			)
		end
	end
	local scope = Scope.new(parent)
	-- Present the shared cooldown on every destination, including while the menu is reopened.
	local function controls()
		local enabled = os.clock() >= nextRequest
		for _, button in buttons do
			button.setEnabled(enabled)
		end
	end
	local elapsed = 0
	scope.add(game:GetService("RunService").Heartbeat:Connect(function(delta)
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

return TeleportView
