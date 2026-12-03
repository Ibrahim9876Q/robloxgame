--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local StateController = require(script.Parent.StateController)

local UI = script.Parent.Parent.UI
local Scope = require(UI.Scope)
local Navigation = require(UI.Navigation)
local RollSession = require(UI.RollSession)
local UpgradeBoards = require(UI.UpgradeBoards)
local UpgradeView = require(UI.UpgradeView)
local RunesView = require(UI.RunesView)
local TitlesView = require(UI.TitlesView)
local StatsView = require(UI.StatsView)
local ClassesView = require(UI.ClassesView)
local GalaxyView = require(UI.GalaxyView)
local TeleportView = require(UI.TeleportView)
local Budget = require(UI.WorldGuiBudget)
local Theme = require(UI.Theme)
local Gui = require(UI.Components.Gui)
local Panel = require(UI.Components.Panel)
local Tabs = require(UI.Components.Tabs)
local Toggle = require(UI.Components.Toggle)

type Render = (Types.ClientState) -> ()
type Setting = "autoRoll" | "reducedEffects" | "hideOtherAuras" | "autoAscend"

local Menu = {}

local function upgrades(parent: Frame): Render
	local tabStrip = Gui.frame(parent, "BoardTabs", UDim2.fromScale(1, 0.112))
	local stack = Gui.frame(parent, "Boards", UDim2.fromScale(1, 0.864), UDim2.fromScale(0, 0.136))
	local tabs: { Tabs.Entry } = {}
	local unlocked: { [string]: boolean } = {}
	local boardIds: { [string]: Types.UpgradeBoardId } = {}
	local selection: Types.UpgradeBoardId = "essence"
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

local function settings(parent: Frame): Render
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	Gui.padding(scroll, 8, 7)
	Gui.list(scroll, 12)

	local function add(key: Setting, label: string, order: number): Toggle.Toggle
		local switch = Toggle.new(
			scroll,
			label,
			UDim2.new(1, -11, 0, 64),
			UDim2.fromScale(0, 0),
			function(value)
				Net.event("SetSetting"):FireServer(key, value)
			end
		)
		switch.root.LayoutOrder = order
		return switch
	end

	local autoRoll = add("autoRoll", "Auto Roll", 1)
	local reduced = add("reducedEffects", "Reduced Effects", 2)
	local hide = add("hideOtherAuras", "Hide Other Auras", 3)
	local autoAscend = add("autoAscend", "Auto Ascend", 4)
	return function(state)
		local flags = state.data.settings
		autoRoll.set(flags.autoRoll, state.data.zones.aura_shrine == true)
		reduced.set(flags.reducedEffects)
		hide.set(flags.hideOtherAuras)
		autoAscend.root.Visible = state.stats.autoAscendUnlocked
		autoAscend.set(flags.autoAscend, state.stats.autoAscendUnlocked)
	end
end

local builders: { [Navigation.PageId]: (Frame) -> Render } = {
	upgrades = upgrades,
	runes = RunesView.new,
	titles = function(parent)
		return TitlesView.new(parent, false)
	end,
	stats = StatsView.new,
	settings = settings,
	classes = ClassesView.new,
	galaxy = GalaxyView.new,
}

local function stagger(content: Frame)
	local function rows(container: GuiObject): { GuiObject }
		local children: { GuiObject } = {}
		for _, child in container:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				table.insert(children, child)
			end
		end
		for _, child in children do
			if child:IsA("ScrollingFrame") or child.Name == "Boards" or #children == 1 then
				local nested = rows(child)
				if #nested > 1 then
					return nested
				end
			end
		end
		return children
	end

	local scope = Scope.new(content)
	local entries = rows(content)
	table.sort(entries, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for index, entry in entries do
		if index > 8 then
			break
		end
		local existing = entry:FindFirstChildOfClass("UIScale")
		local scale = existing or Gui.scale(entry)
		local normal = scale.Scale
		scale.Scale = normal * 0.93
		local tween = Theme.tween(
			scale,
			TweenInfo.new(
				0.25,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out,
				0,
				false,
				(index - 1) * 0.032
			),
			{ Scale = normal }
		)
		scope.onDestroy(function()
			tween:Cancel()
		end)
	end
end

function Menu.init() end

function Menu.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceMenus", 20)
	local scope = Scope.new(screen)
	local selected: Navigation.PageId? = nil
	local content: Frame? = nil
	local draw: Render? = nil

	local function clear()
		selected = nil
		draw = nil
		if content then
			content:Destroy()
			content = nil
		end
		Budget.fit(playerGui, Players.LocalPlayer)
	end
	local window: Panel.Window? = nil
	local function close()
		if window and selected then
			selected = nil
			draw = nil
			window.setOpen(false, Theme.reduced(), clear)
		end
	end
	local builtWindow = Panel.window(root, close)
	window = builtWindow

	scope.add(Navigation.open:Connect(function(id)
		local state = StateController.get()
		local def = Navigation.byId[id]
		local zone = def.zone
		if not state or (zone and not state.data.zones[zone]) then
			return
		end
		if selected == id then
			return
		end
		local opening = selected == nil
		clear()
		selected = id
		local frame = Gui.frame(builtWindow.panel.body, def.title, UDim2.fromScale(1, 1))
		content = frame
		local render: Render
		if id == "teleport" then
			render = TeleportView.new(frame, function()
				if selected == "teleport" then
					close()
				end
			end)
		else
			render = builders[id](frame)
		end
		draw = render
		builtWindow.panel.setHeading(def.title, def.accent, def.id)
		render(state)
		if opening then
			builtWindow.setOpen(true, state.data.settings.reducedEffects)
		end
		if not state.data.settings.reducedEffects then
			stagger(frame)
		end
		Budget.fit(playerGui, Players.LocalPlayer)
	end))

	scope.state(function(state)
		if selected and draw then
			local zone = Navigation.byId[selected].zone
			if zone and not state.data.zones[zone] then
				close()
			else
				draw(state)
			end
		end
	end)
	RollSession.start(playerGui)
end

return Menu
