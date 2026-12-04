--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Cards = require(script.Parent.RunesViewCards)
local Layout = require(script.Parent.RuneCardLayout)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local Budget = require(script.Parent.WorldGuiBudget)
local Scope = require(script.Parent.Scope)
local MenuView = require(script.Parent.MenuView)

local RunesView = {}
type Draw = (Types.ClientState) -> ()
local DIVIDER = Color3.fromRGB(65, 91, 114)

local function buildPool(parent: Frame, toolbar: Frame, altar: Types.RuneAltarDef): Draw
	local grid = Gui.frame(parent, "RuneCards", UDim2.fromScale(1, 1))
	local pool = Catalog.pools[altar.id]
	local cards: { Frame } = {}
	local draws: { (number, number, boolean, boolean) -> () } = {}
	for index, rune in pool do
		cards[index], draws[index] = Cards.rune(grid, rune)
	end

	local page = 1
	local pages = 1
	local arrange: () -> ()
	local previous = Controls.action(
		toolbar,
		"<",
		UDim2.fromScale(0.26, 1),
		UDim2.fromScale(0, 0),
		altar.color,
		function()
			page = math.max(1, page - 1)
			arrange()
		end,
		18
	)
	local nextPage = Controls.action(
		toolbar,
		">",
		UDim2.fromScale(0.26, 1),
		UDim2.fromScale(0.74, 0),
		altar.color,
		function()
			page = math.min(pages, page + 1)
			arrange()
		end,
		18
	)
	local pageText = Kit.text(toolbar, "", {
		size = UDim2.fromScale(0.45, 1),
		position = UDim2.fromScale(0.275, 0),
		textSize = 16,
	})
	arrange = function()
		local size = grid.AbsoluteSize
		local layout = Layout.fit(math.floor(size.X), math.floor(size.Y), #cards)
		pages = layout.pages
		page = math.clamp(page, 1, pages)
		toolbar.Visible = pages > 1
		pageText.Text = string.format("%d / %d", page, pages)
		previous.setEnabled(page > 1)
		nextPage.setEnabled(page < pages)
		local firstIndex = (page - 1) * layout.pageSize + 1
		for index, card in cards do
			local slot = index - firstIndex
			card.Visible = slot >= 0 and slot < layout.pageSize
			if card.Visible then
				local column = slot % layout.columns
				local row = math.floor(slot / layout.columns)
				card.Size = UDim2.fromOffset(layout.width, layout.height)
				card.Position = UDim2.fromOffset(
					column * (layout.width + layout.gap),
					row * (layout.height + layout.gap)
				)
			end
		end
	end
	Scope.new(grid).add(grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange))
	arrange()
	local lastLuck, lastOpened = -1, -1
	local chances: { number } = {}
	return function(state)
		local stats = Formulas.altarStats(state.data, altar.id, state.stats)
		local progress = state.data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		if stats.luck ~= lastLuck or opened ~= lastOpened then
			chances = Catalog.probabilities(altar.id, stats.luck, opened)
			lastLuck, lastOpened = stats.luck, opened
		end
		local reduced = state.data.settings.reducedEffects
		for index, rune in pool do
			draws[index](
				state.data.runes[rune.id] or 0,
				chances[index],
				Formulas.runeUnlocked(altar.id, rune.id, opened),
				reduced
			)
		end
	end
end

function RunesView.new(parent: Frame): Draw
	local scope = Scope.new(parent)
	local tabs =
		Gui.frame(parent, "AltarTabs", UDim2.fromScale(0.98, 0.12), UDim2.fromScale(0.01, 0))
	local subtitle = Kit.text(parent, "", {
		size = UDim2.fromScale(0.35, 0.09),
		position = UDim2.fromScale(0.325, 0.14),
		colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(196, 195, 205) },
		textSize = 20,
	})
	local toolbar =
		Gui.frame(parent, "RunePages", UDim2.fromScale(0.21, 0.08), UDim2.fromScale(0.78, 0.14))
	local divider = Kit.divider(parent, {
		width = UDim.new(0.22, 0),
		position = UDim2.fromScale(0.165, 0.188),
		color = DIVIDER,
	})
	local body =
		Gui.frame(parent, "Altar", UDim2.fromScale(0.98, 0.75), UDim2.fromScale(0.01, 0.24))
	local selected = Config.RuneAltars[1]
	local active: Types.RuneAltarDef? = nil
	local wasLocked: boolean? = nil
	local update: Draw? = nil
	local latest: Types.ClientState? = nil
	local outlines: { [string]: UIStroke } = {}
	local tabButtons: { GuiButton } = {}

	local function draw(state: Types.ClientState)
		latest = state
		local altar = selected
		local locked = not Formulas.altarUnlocked(state.data, altar.id)
		if active ~= altar or wasLocked ~= locked then
			active, wasLocked = altar, locked
			body:ClearAllChildren()
			toolbar:ClearAllChildren()
			toolbar.Visible = false
			subtitle.Text = altar.name
			for id, outline in outlines do
				outline.Enabled = id == altar.id
			end
			update = if locked then Cards.locked(body, altar) else buildPool(body, toolbar, altar)
			local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
			if playerGui then
				Budget.fit(playerGui, Players.LocalPlayer)
			end
		end
		if update then
			update(state)
		end
	end

	for index, altar in Config.RuneAltars do
		local short = altar.name:gsub(" Rune$", "")
		local tab = Kit.tab(tabs, {
			label = string.upper(short),
			color = Kit.colors[altar.id] or altar.color,
			onClick = function()
				local state = latest
				if state and altar ~= selected then
					selected = altar
					draw(state)
				end
			end,
		})
		tab.Name = altar.id
		tabButtons[index] = tab
		local outline = Gui.stroke(tab, Color3.fromRGB(230, 245, 255), 3, 0.06)
		outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		outline.Enabled = altar == selected
		outlines[altar.id] = outline
	end
	local function resize()
		local size = parent.AbsoluteSize
		local w, h = math.floor(size.X), math.floor(size.Y)
		if w <= 0 or h <= 0 then
			return
		end
		local inset = if w >= 520 then 8 else 5
		local gap = if w >= 520 then 7 else 4
		local tabHeight = math.clamp(math.floor(h * 0.11), 26, 48)
		local tabWidth = math.floor((w - inset * 2 - gap * (#tabButtons - 1)) / #tabButtons)
		local toolbarHeight = if h < 280 then 22 else 27
		local toolbarTop = tabHeight + gap * 2
		local bodyTop = toolbarTop + toolbarHeight + gap
		tabs.Position = UDim2.fromOffset(inset, gap)
		tabs.Size = UDim2.fromOffset(w - inset * 2, tabHeight)
		for index, tab in tabButtons do
			tab.Size = UDim2.fromOffset(tabWidth, tabHeight)
			tab.Position = UDim2.fromOffset((index - 1) * (tabWidth + gap), 0)
		end
		subtitle.Size = UDim2.new(0.35, 0, 0, toolbarHeight)
		subtitle.Position = UDim2.new(0.325, 0, 0, toolbarTop)
		toolbar.Size = UDim2.new(0.23, 0, 0, toolbarHeight)
		toolbar.Position = UDim2.new(0.77, -inset, 0, toolbarTop)
		divider.Position = UDim2.new(0.165, 0, 0, toolbarTop + math.floor(toolbarHeight / 2))
		body.Position = UDim2.fromOffset(inset, bodyTop)
		body.Size = UDim2.fromOffset(w - inset * 2, math.max(0, h - bodyTop - inset))
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	return draw
end

local window = MenuView.new("Runes", "runes", Kit.colors.runes, RunesView.new)
RunesView.open = window.open
RunesView.close = window.close

return RunesView
