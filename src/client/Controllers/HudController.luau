--!strict
-- Ref 03 + phase 9 HUD at 1920×1080: ~88 px square, ~10 px between
-- buttons, centered at bottom with a 22 px margin. Dark 2–3 px rim,
-- 3 px corners, glossy diagonal mid-stop and 2.5 px text outline.
-- Selection gets a 1.5 px white frame and a ~5 px lift.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Kit = require(UI.Kit)
local Glyphs = require(UI.Kit.Glyphs)
local Scope = require(UI.Scope)
local Navigation = require(UI.Navigation)
local Gui = require(UI.Components.Gui)
local StateController = require(script.Parent.StateController)
local Announcement = require(UI.Announcement)
local HudWallet = require(UI.HudWallet)
local HudStatus = require(UI.HudStatus)
local WorldContext = require(UI.WorldContext)
local RuneGainFeed = require(UI.RuneGainFeed)
local Budget = require(UI.WorldGuiBudget)

local Hud = {}
local buttonSize = 88
local gap = 10
local dockWidth = (buttonSize + gap) * #Navigation.pages - gap

local function mountDock(root: Frame, scope: Scope.Scope, screen: ScreenGui)
	local dock = Gui.frame(
		root,
		"MenuDock",
		UDim2.fromScale(dockWidth / 1920, buttonSize / 1080),
		UDim2.fromScale(0.5, 0.98)
	)
	dock.AnchorPoint = Vector2.new(0.5, 1)
	Gui.aspect(dock, dockWidth / buttonSize)
	-- Keep controls near 44 px on landscape phones and above the touch controls on portrait.
	local function layout()
		local size = root.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		local touch = UserInputService.TouchEnabled
		local portrait = size.X < size.Y
		local compact = size.Y < 600
		dock.Size = if portrait
			then UDim2.fromScale(0.96, 0.14)
			elseif compact then UDim2.fromScale(0.68, 0.13)
			else UDim2.fromScale(dockWidth / 1920, buttonSize / 1080)
		dock.Position = UDim2.fromScale(0.5, if touch and portrait then 0.86 else 0.98)
	end
	layout()
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))

	local selection: { [Navigation.PageId]: (boolean) -> () } = {}
	for index, page in Navigation.pages do
		local x = (index - 1) * (buttonSize + gap) / dockWidth
		local button = Kit.bigButton(dock, {
			label = page.caption or string.upper(page.title),
			icon = page.id,
			color = page.accent,
			size = UDim2.fromScale(buttonSize / dockWidth, 1),
			position = UDim2.fromScale(x, 0),
			onClick = function()
				Navigation.open:Fire(page.id)
			end,
		})
		local ring = Gui.stroke(button, Color3.fromRGB(255, 255, 255), 1.5, 0.14)
		ring.Enabled = false
		local motion: Tween? = nil
		selection[page.id] = function(on)
			if motion then
				motion:Cancel()
			end
			ring.Enabled = on
			local position = UDim2.fromScale(x, if on then -0.06 else 0)
			if Theme.reduced() then
				button.Position = position
			else
				motion = Theme.tween(button, Theme.quick, { Position = position })
			end
		end
		scope.onDestroy(function()
			if motion then
				motion:Cancel()
			end
		end)
	end
	local selected: Navigation.PageId? = nil
	scope.add(Navigation.changed:Connect(function(page)
		local previous = if selected then selection[selected] else nil
		if previous then
			previous(false)
		end
		selected = page
		local apply = if page then selection[page] else nil
		if apply then
			apply(true)
		end
		screen.DisplayOrder = if page then 22 else 10
	end))
end

function Hud.init() end

function Hud.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceHUD", 10)
	screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local scope = Scope.new(screen)
	local dockScreen, dockRoot = Gui.screen(playerGui, "EssenceMenuDock", 10)
	dockScreen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	scope.onDestroy(function()
		dockScreen:Destroy()
	end)
	local RuneController = require(script.Parent.RuneController)
	local runeScreen, runeRoot = Gui.screen(playerGui, "EssenceRuneFeed", 23)
	runeScreen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	RuneGainFeed.mount(runeRoot, RuneController.feed)
	scope.onDestroy(function()
		runeScreen:Destroy()
	end)
	local drawWallet = HudWallet.mount(root, scope)
	local fill, stripScreen = HudStatus.strip(playerGui, scope)
	local drawProgress = HudStatus.progress(root, fill, player)
	local eventScreen = HudStatus.eventPill(playerGui, player, scope)
	HudStatus.boosts(root, player, scope)
	mountDock(dockRoot, Scope.new(dockScreen), dockScreen)
	local function refreshVisibility()
		local show = playerGui:GetAttribute("SkillTreeOpen") ~= true
		screen.Enabled = show
		runeScreen.Enabled = show
		dockScreen.Enabled = show
		stripScreen.Enabled = show
		eventScreen.Enabled = show
	end
	scope.add(playerGui:GetAttributeChangedSignal("SkillTreeOpen"):Connect(refreshVisibility))
	refreshVisibility()
	local showZone = Announcement.new(root, true)
	local zone: Types.ZoneId? = nil
	local elapsed = 0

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
			if def then
				showZone(def.name, def.description, def.accent, state.data.settings.reducedEffects)
			end
		end
	end))
	scope.state(function(state)
		if drawWallet(state) then
			Budget.fit(playerGui, player)
		end
		drawProgress(state)
	end)
	if RunService:IsStudio() then
		Glyphs.selfTest()
		for _, page in Navigation.pages do
			assert(
				Glyphs.hasVisiblePieces(dockRoot, page.id),
				"HUD button glyph is missing: " .. page.id
			)
		end
		assert(Glyphs.hasVisiblePieces(root, "runeDust"), "Rune Dust glyph is missing")
	end
end

return Hud
