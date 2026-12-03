--!strict
-- Refs 06–09 + capture-04/06 at 1920x1080: body ~858x504 px with a ~70 px header
-- above it. Tabs ~254x50 px on ~270 px centers, inset ~16 px horizontally, ~16 px
-- from the top. The rail clips after ~3.3 tabs and scrolls independently of the pool.
-- Subtitle centered ~95 px down between dim blue-gray (33,42,54) diamonds.
-- Body samples (5,2,19) at the top through (0,2,3) at the foot. Tabs use the Kit's
-- diagonal gloss, 2 px corners/border, and ~2.5 px black text strokes. Selection
-- adds a 1.5 px silver-white outline. Card crop begins ~123 px from the body's top.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Cards = require(script.Parent.RunesViewCards)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Budget = require(script.Parent.WorldGuiBudget)
local Scope = require(script.Parent.Scope)
local MenuView = require(script.Parent.MenuView)

local RunesView = {}
type Draw = (Types.ClientState) -> ()
local DIVIDER = Color3.fromRGB(33, 42, 54)

local function rail(
	parent: Frame,
	name: string,
	y: number,
	height: number,
	gap: number
): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = name
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, height)
	scroll.Position = UDim2.fromScale(0, y)
	scroll.CanvasSize = UDim2.fromScale(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(137, 174, 198)
	scroll.ScrollBarImageTransparency = 0.52
	scroll.HorizontalScrollBarInset = Enum.ScrollBarInset.Always
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.None
	scroll.Parent = parent
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.017, 0)
	padding.PaddingRight = padding.PaddingLeft
	padding.Parent = scroll
	local list = Gui.list(scroll, 0, true)
	list.Padding = UDim.new(gap, 0)
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	return scroll
end

local function buildPool(parent: Frame, altar: Types.RuneAltarDef): Draw
	local scroll = rail(parent, "RuneCards", 0, 1, 0.016)
	local pool = Catalog.pools[altar.id]
	local draws: { (number, number, boolean, boolean) -> () } = {}
	for index, rune in pool do
		draws[index] = Cards.rune(scroll, rune, index)
	end
	Cards.fit(scroll)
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
	local tabs = rail(parent, "AltarTabs", 0.02, 0.126, 0.016)
	local subtitle = Kit.text(parent, "", {
		size = UDim2.fromScale(0.205, 0.06),
		position = UDim2.fromScale(0.3975, 0.157),
		colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(196, 195, 205) },
		stroke = 1.5,
		textSize = 20,
	})
	subtitle.FontFace = Kit.font("Bold")
	local dividers: { Frame } = {}
	for index, x in { 0.331, 0.669 } do
		dividers[index] = Kit.divider(
			parent,
			{ width = UDim.new(0.132, 0), position = UDim2.fromScale(x, 0.187), color = DIVIDER }
		)
	end
	local body = Gui.frame(parent, "Altar", UDim2.fromScale(1, 0.747), UDim2.fromScale(0, 0.231))
	local selected = Config.RuneAltars[1]
	local active: Types.RuneAltarDef? = nil
	local wasLocked: boolean? = nil
	local update: Draw? = nil
	local latest: Types.ClientState? = nil
	local outlines: { [string]: UIStroke } = {}
	local tabAspects: { UIAspectRatioConstraint } = {}

	local function draw(state: Types.ClientState)
		latest = state
		local altar = selected
		local locked = not Formulas.altarUnlocked(state.data, altar.id)
		if active ~= altar or wasLocked ~= locked then
			active, wasLocked = altar, locked
			body:ClearAllChildren()
			subtitle.Text = altar.name
			for id, outline in outlines do
				outline.Enabled = id == altar.id
			end
			update = if locked then Cards.locked(body, altar) else buildPool(body, altar)
			local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
			if playerGui then
				Budget.fit(playerGui, Players.LocalPlayer)
			end
		end
		if update then
			update(state)
		end
	end

	for _, altar in Config.RuneAltars do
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
		tab.LayoutOrder = altar.order
		tab.Size = UDim2.fromScale(0.294, 0.82)
		tabAspects[altar.order] = Gui.aspect(tab, 5.04)
		local selectedFrame =
			Gui.frame(tab, "Selection", UDim2.fromScale(0.992, 0.94), UDim2.fromScale(0.004, 0.03))
		Gui.corner(selectedFrame, 2)
		local outline = Gui.stroke(selectedFrame, Color3.fromRGB(230, 245, 255), 1.5, 0.06)
		outline.Enabled = altar == selected
		outlines[altar.id] = outline
	end
	local function resize()
		local size = parent.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		-- Keep a usable touch height as the menu gets shallower in landscape.
		local tabHeight = math.clamp(54 / size.Y, 0.126, 0.26)
		local extra = tabHeight - 0.126
		tabs.Size = UDim2.fromScale(1, tabHeight)
		subtitle.Position = UDim2.fromScale(0.3975, 0.157 + extra)
		for index, x in { 0.331, 0.669 } do
			dividers[index].Position = UDim2.fromScale(x, 0.187 + extra)
		end
		body.Position = UDim2.fromScale(0, 0.231 + extra)
		body.Size = UDim2.fromScale(1, 0.747 - extra)
		local tabAspect = math.clamp(0.294 * size.X / 42, 3.45, 5.04)
		for _, aspect in tabAspects do
			aspect.AspectRatio = tabAspect
		end
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	return draw
end

local window = MenuView.new("Runes", "runes", Kit.colors.runes, RunesView.new)
RunesView.open = window.open
RunesView.close = window.close

return RunesView
