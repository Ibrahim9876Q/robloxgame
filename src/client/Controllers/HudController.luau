--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Icons = require(UI.Icons)
local Scope = require(UI.Scope)
local Navigation = require(UI.Navigation)
local ComboMeter = require(UI.ComboMeter)
local Gui = require(UI.Components.Gui)
local Button = require(UI.Components.Button)
local StateController = require(script.Parent.StateController)
local Announcement = require(UI.Announcement)
local HudWallet = require(UI.HudWallet)
local WorldContext = require(UI.WorldContext)
local ProgressBar = require(UI.Components.ProgressBar)

local Hud = {}
local function buildProgress(root: Frame, scope: Scope.Scope): (Frame, (Types.ClientState) -> ())
	local panel, tint = Gui.tintedSlab(
		root,
		"AscensionProgress",
		UDim2.fromScale(0.54, 0.17),
		UDim2.fromScale(0.5, 0.024),
		Theme.muted,
		false
	)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	Gui.aspect(panel, 6.1)
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(520, 84)
	cap.Parent = panel
	Gui.left(
		Gui.text(
			panel,
			"PROGRESS TO ASCENSION",
			UDim2.fromScale(0.57, 0.32),
			UDim2.fromScale(0.04, 0.085),
			21,
			true
		)
	)
	local tier =
		Gui.text(panel, "", UDim2.fromScale(0.34, 0.30), UDim2.fromScale(0.62, 0.095), 19, true)
	tier.TextXAlignment = Enum.TextXAlignment.Right
	local bar = ProgressBar.new(panel, UDim2.fromScale(0.92, 0.40), UDim2.fromScale(0.04, 0.47))
	local pulse: Tween? = nil
	local pulsing = false
	local lastTier: number?
	scope.onDestroy(function()
		if pulse then
			pulse:Cancel()
		end
	end)

	return panel,
		function(state)
			local stats, data = state.stats, state.data
			local essenceTier = Theme.tier(stats.essenceTier)
			if lastTier ~= stats.essenceTier then
				lastTier = stats.essenceTier
				tint(essenceTier.accent)
			end
			tier.Text = string.upper(essenceTier.name) .. " TIER"
			tier.TextColor3 = Theme.readable(essenceTier.color)
			local amount = BigNum.format(data.essenceThisAscension)
				.. " / "
				.. BigNum.format(stats.ascendRequirement)
			bar.label.Text = if stats.canAscend then "ASCEND READY   •   " .. amount else amount
			bar.set(
				Theme.fraction(data.essenceThisAscension, stats.ascendRequirement),
				essenceTier.color,
				essenceTier.accent,
				data.settings.reducedEffects
			)
			local animate = stats.canAscend and not data.settings.reducedEffects
			if animate ~= pulsing then
				pulsing = animate
				if pulse then
					pulse:Cancel()
				end
				bar.label.TextTransparency = 0
				if pulsing then
					pulse = Theme.tween(
						bar.label,
						TweenInfo.new(
							0.56,
							Enum.EasingStyle.Sine,
							Enum.EasingDirection.InOut,
							-1,
							true
						),
						{
							TextTransparency = 0.32,
						}
					)
				end
			end
		end
end

local function buildDock(root: Frame): (Frame, (Types.ClientState) -> ())
	local dock = Gui.slab(
		root,
		"MenuDock",
		UDim2.fromScale(0.58, 0.19),
		UDim2.fromScale(0.5, 0.985),
		Theme.rare
	)
	dock.AnchorPoint = Vector2.new(0.5, 1)
	Gui.aspect(dock, 7.6)
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(590, 77)
	cap.Parent = dock
	local controls =
		Gui.frame(dock, "Controls", UDim2.fromScale(0.97, 0.87), UDim2.fromScale(0.015, 0.055))
	local layout = Gui.list(controls, 0, true)
	layout.Padding = UDim.new(0.014, 0)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local locks: { (Types.ClientState) -> () } = {}
	for index, page in Navigation.pages do
		local button = Button.new(
			controls,
			"",
			UDim2.fromScale(0.125, 0.99),
			UDim2.fromScale(0, 0),
			page.accent,
			function()
				Navigation.open:Fire(page.id)
			end
		)
		Gui.square(button.root)
		button.root.Name = page.title
		button.root.LayoutOrder = index
		button.label.Text = page.title
		button.label.Size = UDim2.fromScale(0.95, 0.27)
		button.label.Position = UDim2.fromScale(0.025, 0.68)
		local textCap = button.label:FindFirstChildOfClass("UITextSizeConstraint")
		if textCap then
			textCap.MaxTextSize = 13
		end
		local icon = Icons.new(
			button.face,
			page.id,
			UDim2.fromScale(0.58, 0.58),
			UDim2.fromScale(0.21, 0.06),
			Theme.readable(page.accent)
		)
		local zone = page.zone
		if zone then
			local badge = Icons.new(
				button.face,
				"locked",
				UDim2.fromScale(0.53, 0.53),
				UDim2.fromScale(0.235, 0.08),
				Theme.muted
			)
			local function lock(unlocked: boolean)
				button.setEnabled(unlocked)
				icon.root.Visible = unlocked
				badge.root.Visible = not unlocked
			end
			lock(false)
			table.insert(locks, function(state)
				lock(state.data.zones[zone] == true)
			end)
		end
	end

	return dock, function(state)
		for _, lock in locks do
			lock(state)
		end
	end
end

function Hud.init() end

function Hud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceHUD", 10)
	local scope = Scope.new(screen)
	local drawWallet = HudWallet.mount(root)
	local progress, drawProgress = buildProgress(root, scope)
	local dock, drawDock = buildDock(root)
	local combo = ComboMeter.new(root, player)
	local comboScale = Gui.scale(combo)
	local showZone = Announcement.new(root, true)
	local zone: Types.ZoneId? = nil
	local elapsed = 0

	local function resize()
		local view = root.AbsoluteSize
		if view.X < 1 or view.Y < 1 then
			return
		end
		comboScale.Scale = ComboMeter.scale(math.min(view.X / 610, view.Y / 565, 1.12))
		combo.Position = UDim2.new(0.5, 0, 0.024, progress.AbsoluteSize.Y + 8)
		local portraitTouch = UserInputService.TouchEnabled and view.X < view.Y
		dock.Position = UDim2.fromScale(0.5, if portraitTouch then 0.85 else 0.979)
		dock.Size = UDim2.fromScale(if view.X < view.Y then 0.94 else 0.58, 0.19)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	scope.add(progress:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()

	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 0.18 then
			return
		end
		elapsed = 0
		local state = StateController.get()
		if not state then
			return
		end
		local position = WorldContext.position(player)
		local def = if position then WorldContext.zoneAt(position) else nil
		local nextZone: Types.ZoneId? = if def then def.id else nil
		if zone ~= nextZone then
			zone = nextZone
			drawWallet(state, zone)
			if def then
				showZone(def.name, def.description, def.accent, state.data.settings.reducedEffects)
			end
		end
	end))
	scope.state(function(state)
		drawWallet(state, zone)
		drawProgress(state)
		drawDock(state)
	end)
end

return Hud
