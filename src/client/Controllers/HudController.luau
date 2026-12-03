--!strict
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Types = require(Shared.Types)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Icons = require(UI.Icons)
local Scope = require(UI.Scope)
local Navigation = require(UI.Navigation)
local ComboMeter = require(UI.ComboMeter)
local Gui = require(UI.Components.Gui)
local Button = require(UI.Components.Button)
local Pill = require(UI.Components.Pill)
local ProgressBar = require(UI.Components.ProgressBar)

local Hud = {}
local ZERO = BigNum.zero()

local function relevant(id: Types.CurrencyId, data: Types.PlayerData): boolean
	if id == "essence" then
		return true
	end
	if id == "shards" then
		return data.ascensions > 0
			or data.transcendences > 0
			or BigNum.gt(Theme.balance(data, "shards"), ZERO)
	elseif id == "runeDust" then
		return data.zones.rune_sanctum == true
	elseif id == "energy" then
		return data.zones.storm_spire == true
	end
	return data.transcendences > 0 or BigNum.gt(Theme.balance(data, "aether"), ZERO)
end

local function buildWallet(root: Frame): (Frame, (Types.ClientState) -> ())
	local wallet = Gui.frame(root, "Currencies", UDim2.fromOffset(226, 326))
	Gui.list(wallet, 8)
	local pills: { [string]: Pill.Pill } = {}
	for _, def in Config.Currencies do
		local pill = Pill.new(wallet, def)
		pill.root.Visible = def.id == "essence"
		pills[def.id] = pill
	end

	return wallet,
		function(state)
			local stats, data = state.stats, state.data
			for _, def in Config.Currencies do
				local pill = pills[def.id]
				pill.root.Visible = relevant(def.id, data)
				if pill.root.Visible then
					local rateText = ""
					if def.id == "essence" and stats.spawnInterval > 0 then
						local rate = BigNum.mulNum(
							stats.essenceValue,
							stats.spawnAmount / stats.spawnInterval
						)
						rateText = "+" .. BigNum.format(rate) .. "/s"
					end
					pill.set(
						Theme.balance(data, def.id),
						Theme.currencyColor(def.id, stats.essenceTier),
						rateText,
						data.settings.reducedEffects
					)
				end
			end
		end
end

local function buildProgress(root: Frame, scope: Scope.Scope): (Frame, (Types.ClientState) -> ())
	local panel, tint = Gui.tintedSlab(
		root,
		"AscensionProgress",
		UDim2.fromOffset(548, 100),
		UDim2.fromScale(0.5, 0),
		Theme.muted,
		false
	)
	panel.AnchorPoint = Vector2.new(0.5, 0)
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
	local dock = Gui.frame(root, "MenuDock", UDim2.fromOffset(460, 82), UDim2.fromScale(0.5, 1))
	dock.AnchorPoint = Vector2.new(0.5, 1)
	local layout = Gui.list(dock, 12, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local locks: { (Types.ClientState) -> () } = {}
	for index, page in Navigation.pages do
		local button = Button.new(
			dock,
			"",
			UDim2.fromOffset(82, 82),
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
		local cap = button.label:FindFirstChildOfClass("UITextSizeConstraint")
		if cap then
			cap.MaxTextSize = 13
		end
		local icon = Icons.new(
			button.face,
			page.id,
			UDim2.fromScale(0.58, 0.58),
			UDim2.fromScale(0.21, 0.06),
			Theme.text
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
	local wallet, drawWallet = buildWallet(root)
	local progress, drawProgress = buildProgress(root, scope)
	local dock, drawDock = buildDock(root)
	local combo = ComboMeter.new(root, player)
	local walletScale, progressScale, dockScale =
		Gui.scale(wallet), Gui.scale(progress), Gui.scale(dock)
	local comboScale = Gui.scale(combo)

	local function resize()
		local view = root.AbsoluteSize
		if view.X < 1 or view.Y < 1 then
			return
		end
		local unit = math.min(view.X / 610, view.Y / 580, 1.22)
		local compact = view.X < 950 * unit
		progressScale.Scale = math.min(unit, view.X / 575)
		dockScale.Scale = math.min(math.max(unit, 0.70), view.X / 496)
		local touchClearance = if UserInputService.TouchEnabled and view.X < view.Y
			then math.clamp(view.Y * 0.14, 75, 112)
			else 12
		comboScale.Scale = ComboMeter.scale(progressScale.Scale)
		local comboTop = 18 + 100 * progressScale.Scale
		local comboLeft = (view.X - combo.Size.X.Offset * comboScale.Scale) / 2
		local walletWidth = 226 * math.min(unit, view.X / 650)
		local overlapsCombo = compact and combo.Visible and 9 + walletWidth > comboLeft - 8
		local walletTop = if overlapsCombo
			then comboTop + ComboMeter.HEIGHT * comboScale.Scale + 8
			else 19 + 100 * progressScale.Scale
		local availableHeight =
			math.max(0, view.Y - touchClearance - walletTop - 82 * dockScale.Scale - 4)
		local dockLeft = (view.X - 460 * dockScale.Scale) / 2
		local centeredHeight = view.Y - 2 * (touchClearance + 82 * dockScale.Scale + 5)
		local centeredScale = if 18 + 226 * unit > dockLeft
			then math.max(0.24, math.min(unit, centeredHeight / 326))
			else unit
		walletScale.Scale = if compact
			then math.max(0.24, math.min(unit, view.X / 650, availableHeight / 326))
			else centeredScale
		progress.Position = UDim2.new(0.5, 0, 0, 8)
		combo.Position = UDim2.new(0.5, 0, 0, comboTop)
		dock.Position = UDim2.new(0.5, 0, 1, -touchClearance)
		wallet.AnchorPoint = if compact then Vector2.new(0, 0) else Vector2.new(0, 0.5)
		wallet.Position = if compact
			then UDim2.fromOffset(9, walletTop)
			else UDim2.new(0, 18, 0.5, 0)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	scope.add(combo:GetPropertyChangedSignal("Visible"):Connect(resize))
	scope.add(combo:GetPropertyChangedSignal("Size"):Connect(resize))
	resize()
	scope.state(function(state)
		drawWallet(state)
		drawProgress(state)
		drawDock(state)
	end)
end

return Hud
