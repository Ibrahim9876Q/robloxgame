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
		UDim2.new(0.5, 0, 1, -22)
	)
	dock.AnchorPoint = Vector2.new(0.5, 1)
	-- Keep controls near 44 px on landscape phones and above the touch controls on portrait.
	local dockButtons: { GuiButton } = {}
	local motions: { [number]: Tween } = {}
	local selected: Navigation.PageId? = nil
	local tileSize = 0
	local function tilePosition(index: number, on: boolean): UDim2
		return UDim2.fromOffset(
			math.round((index - 1) * (buttonSize + gap) / buttonSize * tileSize),
			if on then -math.round(tileSize * 0.06) else 0
		)
	end
	local function layout()
		local size = root.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		local touch = UserInputService.TouchEnabled
		local portrait = size.X < size.Y
		local compact = size.Y < 600
		local widthLimit = if portrait then 0.96 elseif compact then 0.90 else dockWidth / 1920
		local heightLimit = if portrait then 0.14 elseif compact then 0.13 else buttonSize / 1080
		tileSize = math.max(
			1,
			math.floor(math.min(size.X * widthLimit / dockWidth * buttonSize, size.Y * heightLimit))
		)
		local width = tilePosition(#dockButtons, false).X.Offset + tileSize
		local bottomMargin = math.min(
			size.Y * 0.35,
			math.max(10, math.ceil(tileSize * 0.16), math.round(size.Y * 0.02))
		)
		local touchClearance = if touch and portrait then math.round(size.Y * 0.12) else 0
		dock.Size = UDim2.fromOffset(width, tileSize)
		dock.Position = UDim2.new(0.5, 0, 1, -math.ceil(bottomMargin + touchClearance))
		for index, button in dockButtons do
			local motion = motions[index]
			if motion then
				motion:Cancel()
				motions[index] = nil
			end
			button.Size = UDim2.fromOffset(tileSize, tileSize)
			button.Position = tilePosition(index, selected == Navigation.pages[index].id)
		end
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))

	local selection: { [Navigation.PageId]: (boolean) -> () } = {}
	for index, page in Navigation.pages do
		local button = Kit.bigButton(dock, {
			label = page.caption or string.upper(page.title),
			icon = page.id,
			color = page.accent,
			size = UDim2.fromScale(buttonSize / dockWidth, 1),
			position = UDim2.fromScale(0, 0),
			onClick = function()
				Navigation.open:Fire(page.id)
			end,
		})
		dockButtons[index] = button
		local ring = Gui.stroke(button, Color3.fromRGB(255, 255, 255), 1, 0.14)
		ring.Enabled = false
		selection[page.id] = function(on)
			local motion = motions[index]
			if motion then
				motion:Cancel()
				motions[index] = nil
			end
			ring.Enabled = on
			local position = tilePosition(index, on)
			if Theme.reduced() then
				button.Position = position
			else
				motions[index] = Theme.tween(button, Theme.quick, { Position = position })
			end
		end
		scope.onDestroy(function()
			local motion = motions[index]
			if motion then
				motion:Cancel()
			end
		end)
	end
	layout()
	scope.add(Navigation.changed:Connect(function(page)
		local dockPage: Navigation.PageId? = if page == "rebirth"
				or page == "ascension"
				or page == "upgrades"
			then "stats"
			else page
		screen.DisplayOrder = if page then 22 else 10
		if selected == dockPage then
			return
		end
		local previous = if selected then selection[selected] else nil
		if previous then
			previous(false)
		end
		selected = dockPage
		local apply = if dockPage then selection[dockPage] else nil
		if apply then
			apply(true)
		end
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
	dockScreen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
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
