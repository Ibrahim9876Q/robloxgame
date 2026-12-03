--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local StatNames = require(script.Parent.StatNames)
local Catalog = require(script.Parent.RuneCatalog)
local RequirementView = require(script.Parent.RequirementView)
local Budget = require(script.Parent.WorldGuiBudget)

local RunesView = {}
type Draw = (Types.ClientState) -> ()

local function card(scroll: ScrollingFrame, def: Types.RuneDef, index: number)
	local tint = Theme.readable(def.color)
	local tier = Catalog.tiers[Catalog.tier(def)]
	local panel = Gui.tintedSlab(
		scroll,
		def.id,
		UDim2.fromScale(0.31, 0.91),
		UDim2.fromScale(0, 0),
		def.color,
		true
	)
	panel.LayoutOrder = index
	Icons.new(panel, "runes", UDim2.fromScale(0.30, 0.20), UDim2.fromScale(0.35, 0.04), tint)
	local max = 24
	local name =
		Gui.text(panel, "", UDim2.fromScale(0.92, 0.16), UDim2.fromScale(0.04, 0.23), max, true)
	local rarity = Gui.text(
		panel,
		string.upper(tier.name),
		UDim2.fromScale(0.90, 0.08),
		UDim2.fromScale(0.05, 0.39),
		max * 0.58,
		true
	)
	rarity.TextColor3 = tier.color
	local owned =
		Gui.text(panel, "", UDim2.fromScale(0.90, 0.08), UDim2.fromScale(0.05, 0.48), max * 0.66)
	local holder =
		Gui.frame(panel, "Boosts", UDim2.fromScale(0.90, 0.28), UDim2.fromScale(0.05, 0.58))
	local boosts: { TextLabel } = {}
	for order in def.boosts do
		local label = Gui.text(
			holder,
			"",
			UDim2.fromScale(1, 0.25),
			UDim2.fromScale(0, (order - 1) * 0.25),
			max * 0.63,
			true
		)
		label.TextColor3 = if order == 1 then tint else Theme.text
		boosts[order] = label
	end
	local chance =
		Gui.text(panel, "", UDim2.fromScale(0.90, 0.10), UDim2.fromScale(0.05, 0.88), max, true)
	chance.TextColor3 = tier.color
	local lastCount = -1
	local lastChance: number? = nil
	local lastAvailable: boolean? = nil
	return function(count: number, probability: number, available: boolean)
		if count ~= lastCount or lastAvailable ~= available then
			lastCount, lastAvailable = count, available
			local discovered = count > 0
			name.Text = if discovered then def.name else "???"
			name.TextColor3 = if discovered then tint else Theme.muted
			owned.Text = if not available and not discovered
				then "Milestone rune"
				else BigNum.format(count) .. " owned"
			holder.Visible = discovered
			if discovered then
				for order, boost in def.boosts do
					local magnitude = Formulas.runeBoost(def, boost, count)
					local capped = Formulas.runeBoostCapped(def, boost, count)
					boosts[order].Text = (if boost.kind == "add" then "+" else "x")
						.. BigNum.format(magnitude)
						.. " "
						.. StatNames[boost.stat]
						.. (if capped then " [MAX]" else "")
				end
			end
		end
		if lastChance ~= probability then
			lastChance = probability
			chance.Text = Catalog.chance(probability)
		end
	end
end

local function buildPool(parent: Frame, altar: Types.RuneAltarDef): Draw
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 0.84), UDim2.fromScale(0, 0.16))
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.None
	scroll.HorizontalScrollBarInset = Enum.ScrollBarInset.Always
	scroll.ScrollBarImageColor3 = altar.color
	Gui.padding(scroll, 9, 6)
	Gui.list(scroll, 12, true)
	local summary = Gui.left(
		Gui.text(parent, "", UDim2.fromScale(0.92, 0.14), UDim2.fromScale(0.04, 0.01), 18, true)
	)
	summary.TextColor3 = Theme.readable(altar.color)
	local pool = Catalog.pools[altar.id]
	local draws: { (number, number, boolean) -> () } = {}
	for index, def in pool do
		draws[index] = card(scroll, def, index)
	end
	local lastLuck, lastOpened = -1, -1
	local chances: { number } = {}
	local indexStat: Types.StatId = "runeIndex"
	return function(state)
		local stats = Formulas.altarStats(state.data, altar.id, state.stats)
		local progress = state.data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		if stats.luck ~= lastLuck or opened ~= lastOpened then
			chances = Catalog.probabilities(altar.id, stats.luck, opened)
			lastLuck, lastOpened = stats.luck, opened
		end
		local known = 0
		for index, def in pool do
			local count = state.data.runes[def.id] or 0
			if count > 0 then
				known += 1
			end
			draws[index](count, chances[index], Formulas.runeUnlocked(altar.id, def.id, opened))
		end
		local text = string.format(
			"%d/%d discovered   ·   x%s Rune Index Essence",
			known,
			#pool,
			BigNum.format(state.stats.multipliers[indexStat])
		)
		if summary.Text ~= text then
			summary.Text = text
		end
	end
end

function RunesView.new(parent: Frame): Draw
	local tabs = Gui.frame(parent, "Altars", UDim2.fromScale(1, 0.145))
	local list = Gui.list(tabs, 0, true)
	list.Padding = UDim.new(0.014, 0)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local body = Gui.frame(parent, "Altar", UDim2.fromScale(1, 0.83), UDim2.fromScale(0, 0.17))
	local selected = Config.RuneAltars[1]
	local active: Types.RuneAltarDef? = nil
	local wasLocked: boolean? = nil
	local update: Draw? = nil
	local state: Types.ClientState? = nil
	local buttons: { [string]: Button.Button } = {}

	local function draw(nextState: Types.ClientState)
		state = nextState
		local altar = selected
		local locked = not Formulas.altarUnlocked(nextState.data, altar.id)
		if active ~= altar or wasLocked ~= locked then
			active, wasLocked = altar, locked
			body:ClearAllChildren()
			for _, tab in Config.RuneAltars do
				buttons[tab.id].setAccent(
					if tab == altar then tab.color else tab.color:Lerp(Theme.line, 0.55)
				)
			end
			if locked then
				local plate = Gui.tintedSlab(
					body,
					altar.name,
					UDim2.fromScale(0.86, 0.77),
					UDim2.fromScale(0.07, 0.10),
					altar.color,
					true
				)
				Icons.new(
					plate,
					"locked",
					UDim2.fromScale(0.2, 0.24),
					UDim2.fromScale(0.4, 0.06),
					altar.color
				)
				local box = Gui.frame(
					plate,
					"Requirement",
					UDim2.fromScale(0.92, 0.62),
					UDim2.fromScale(0.04, 0.32)
				)
				local requirement = RequirementView.new(box, altar.requirement, altar.color)
				update = function(snapshot)
					requirement(snapshot)
				end
			else
				update = buildPool(body, altar)
			end
			local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
			if playerGui then
				Budget.fit(playerGui, Players.LocalPlayer)
			end
		end
		if update then
			update(nextState)
		end
	end

	for _, altar in Config.RuneAltars do
		local shortName = altar.name:gsub(" Rune$", "")
		local button = Button.new(
			tabs,
			string.upper(shortName),
			UDim2.fromScale(0.18, 0.90),
			UDim2.fromScale(0, 0),
			altar.color,
			function()
				if state and altar ~= selected then
					selected = altar
					draw(state)
				end
			end,
			16,
			true
		)
		button.root.LayoutOrder = altar.order
		buttons[altar.id] = button
	end
	return draw
end

return RunesView
