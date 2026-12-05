--!strict
-- Refs 04–11 and capture-03–07: middle window takes ~49% of 1920 px
-- width and ~55% of 1080 px height, with HUD controls below and game
-- view dimmed by a translucent black veil. Header/body treatment in Kit.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local StateController = require(script.Parent.StateController)

local UI = script.Parent.Parent.UI
local Scope = require(UI.Scope)
local Navigation = require(UI.Navigation)
local RollSession = require(UI.RollSession)
local UpgradeBoards = require(UI.UpgradeBoards)
local UpgradeView = require(UI.UpgradeView)
local AurasView = require(UI.AurasView)
local GalaxyView = require(UI.GalaxyView)
local TeleportView = require(UI.TeleportView)
local SettingsView = require(UI.SettingsView)
local RunesView = require(UI.RunesView)
local StatsView = require(UI.StatsView)
local RebirthView = require(UI.RebirthView)
local AscensionView = require(UI.AscensionView)
local ShopView = require(UI.ShopView)
local SkillTreeView = require(UI.SkillTreeView)
local Budget = require(UI.WorldGuiBudget)
local Kit = require(UI.Kit)
local MenuView = require(UI.MenuView)
local Gui = require(UI.Components.Gui)
local Tabs = require(UI.Components.Tabs)

type Render = (Types.ClientState) -> ()
type View = { open: (Instance) -> (), close: () -> () }
type Active = {
	id: Navigation.PageId,
	container: Frame,
	close: () -> (),
}

local Menu = {}
local initialUpgrade: Types.UpgradeBoardId = "essence"

local function upgrades(parent: Frame): Render
	local tabStrip = Gui.frame(parent, "BoardTabs", UDim2.fromScale(1, 0.112))
	local stack = Gui.frame(parent, "Boards", UDim2.fromScale(1, 0.864), UDim2.fromScale(0, 0.136))
	local tabs: { Tabs.Entry } = {}
	local unlocked: { [string]: boolean } = {}
	local boardIds: { [string]: Types.UpgradeBoardId } = {}
	local selection: Types.UpgradeBoardId = initialUpgrade
	local mounted: string? = nil
	local refresh: Render? = nil
	local draw: Render?
	for _, board in UpgradeBoards.list do
		boardIds[board.id] = board.id
		table.insert(
			tabs,
			{ id = tostring(board.id), name = board.tab, accent = UpgradeBoards.accent(board) }
		)
	end
	local setTabs = Tabs.new(tabStrip, tabs, function(id)
		local state = StateController.get()
		if unlocked[id] and state and draw then
			selection = boardIds[id]
			draw(state)
			local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
			if playerGui then
				Budget.fit(playerGui, Players.LocalPlayer)
			end
		end
	end)
	local function render(state: Types.ClientState)
		for _, board in UpgradeBoards.list do
			unlocked[board.id] = UpgradeBoards.unlocked(board, state)
		end
		if not unlocked[selection] then
			selection = "essence"
		end
		if mounted ~= selection then
			mounted = selection
			stack:ClearAllChildren()
			refresh = UpgradeView.new(stack, selection, false)
		end
		setTabs(selection, unlocked)
		if refresh then
			refresh(state)
		end
	end
	draw = render
	return render
end

local views: { [Navigation.PageId]: View } = {
	shop = ShopView,
	runes = RunesView,
	titles = AurasView,
	stats = StatsView,
	rebirth = MenuView.new("Rebirth", "rebirths", Config.Rebirth.accent, function(parent)
		return RebirthView.new(parent)
	end),
	ascension = MenuView.new("Ascension", "ascensions", Kit.colors.shards, function(parent)
		return AscensionView.new(parent)
	end),
	tree = SkillTreeView,
	teleport = TeleportView,
	settings = SettingsView,
	upgrades = MenuView.new("Upgrades", "upgrades", Kit.colors.upgrades, upgrades),
	galaxy = MenuView.new("Galaxy", "galaxy", Kit.colors.galaxy, function(parent)
		return GalaxyView.new(parent)
	end),
}

local function watchView(container: Frame, onClosed: () -> ())
	local scope = Scope.new(container)
	local function check()
		if not container.Parent then
			return
		end
		for _, child in container:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				return
			end
		end
		onClosed()
	end
	local function watch(child: Instance)
		if child:IsA("GuiObject") then
			scope.add(child:GetPropertyChangedSignal("Visible"):Connect(check))
		end
	end
	for _, child in container:GetChildren() do
		watch(child)
	end
	scope.add(container.ChildAdded:Connect(watch))
	scope.add(container.ChildRemoved:Connect(check))
	check()
end

function Menu.init() end

function Menu.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceMenus", 20)
	screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local scope = Scope.new(screen)
	local scrim = Gui.frame(root, "MenuShade", UDim2.fromScale(1, 1))
	scrim.BackgroundColor3 = Color3.new(0, 0, 0)
	scrim.BackgroundTransparency = 0.48
	scrim.Active = true
	scrim.Visible = false

	local active: Active? = nil
	local function clear(expected: Active)
		if active ~= expected then
			return
		end
		active = nil
		expected.container:Destroy()
		scrim.Visible = false
		Navigation.changed:Fire(nil)
		Budget.fit(playerGui, player)
	end

	local function startPage(route: Navigation.RouteId)
		local id: Navigation.PageId = if route == "classes"
			then "titles"
			elseif route == "rebirthUpgrades" then "upgrades"
			else route
		local previous = active
		if previous and previous.id == id then
			previous.close()
			return
		end
		local state = StateController.get()
		local page = Navigation.byId[id]
		if not state or (page.zone and not state.data.zones[page.zone]) then
			return
		end
		if previous then
			-- Drop the old selection before calling close so the old X callback cannot
			-- release the newly mounted page.
			active = nil
			previous.close()
			previous.container:Destroy()
		end

		local container = Gui.frame(root, page.title .. "View", UDim2.fromScale(1, 1))
		local pageView = views[id]
		local view: Active = { id = id, container = container, close = pageView.close }
		scrim.Visible = true
		active = view
		if id == "titles" then
			AurasView.open(container, if route == "classes" then "classes" else "titles")
		else
			initialUpgrade = if route == "rebirthUpgrades" then "ascension" else "essence"
			pageView.open(container)
		end
		watchView(container, function()
			clear(view)
		end)
		if active == view then
			Navigation.changed:Fire(id)
			Budget.fit(playerGui, player)
		end
	end

	scope.add(Navigation.open:Connect(startPage))
	SkillTreeView.start(playerGui, function()
		local view = active
		if view then
			view.close()
			clear(view)
		end
	end)
	scope.state(function(state)
		local view = active
		if view then
			local zone = Navigation.byId[view.id].zone
			if zone and not state.data.zones[zone] then
				view.close()
			end
		end
	end)
	scope.onDestroy(function()
		local view = active
		if view then
			view.close()
		end
		SkillTreeView.close()
	end)
	RollSession.start(playerGui)
end

return Menu
