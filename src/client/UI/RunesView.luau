--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)

local Gui = require(script.Parent.Components.Gui)
local ProgressBar = require(script.Parent.Components.ProgressBar)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local StatNames = require(script.Parent.StatNames)
local CollectionIndex = require(script.Parent.CollectionIndex)

local RunesView = {}

function RunesView.new(parent: Instance, columns: number): (Types.ClientState) -> ()
	local accent = Theme.zones.rune_sanctum.accent
	local world = columns == 3
	local indexBonus = Gui.left(
		Gui.text(parent, "", UDim2.fromScale(0.94, 0.082), UDim2.fromScale(0.026, 0), 20, true)
	)
	indexBonus.TextColor3 = Theme.readable(accent)
	local cards = Gui.scroll(parent, UDim2.fromScale(1, 0.445), UDim2.fromScale(0, 0.084))
	Gui.padding(cards, 8, 8)
	Gui.grid(cards, columns, if world then 125 else 100, 10)
	local runeUpdates: { ({ [string]: number }) -> () } = {}
	for _, rune in Config.Runes do
		local card =
			Gui.slab(cards, rune.id, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), rune.color)
		card.LayoutOrder = rune.order
		local gem = Icons.new(
			card,
			"runes",
			UDim2.fromScale(0.18, 0.45),
			UDim2.fromScale(0.02, 0.06),
			rune.color
		)
		local name = Gui.left(
			Gui.text(card, "", UDim2.fromScale(0.76, 0.3), UDim2.fromScale(0.21, 0.07), 19, true)
		)
		local odds = Gui.left(
			Gui.text(card, "", UDim2.fromScale(0.76, 0.22), UDim2.fromScale(0.21, 0.40), 15)
		)
		odds.TextColor3 = Theme.muted
		local boost = Gui.left(
			Gui.text(card, "", UDim2.fromScale(0.92, 0.24), UDim2.fromScale(0.055, 0.68), 15, true)
		)
		local lastCount = -1
		table.insert(runeUpdates, function(runes)
			local count = runes[rune.id] or 0
			if count == lastCount then
				return
			end
			lastCount = count
			local found = count > 0
			local color = if found then Theme.readable(rune.color) else Theme.muted
			gem.setColor(color)
			name.TextColor3, boost.TextColor3 = color, color
			name.Text = if found then rune.name else "???"
			odds.Text = "1 / "
				.. BigNum.format(rune.chance)
				.. "   •   "
				.. BigNum.format(count)
				.. " found"
			local additive = rune.stat == "runeBulk" or rune.stat == "collectRange"
			boost.Text = (if additive then "+" else "×")
				.. BigNum.format(Formulas.runeBoost(rune, count))
				.. " "
				.. StatNames[rune.stat]
		end)
	end

	local heading = Gui.left(
		Gui.text(parent, "", UDim2.fromScale(0.95, 0.09), UDim2.fromScale(0.026, 0.54), 22, true)
	)
	heading.TextColor3 = accent
	local milestones = Gui.scroll(parent, UDim2.fromScale(1, 0.36), UDim2.fromScale(0, 0.64))
	Gui.padding(milestones, 8, 7)
	Gui.list(milestones, 8)
	local milestoneUpdates: { (number, boolean) -> () } = {}
	for index, milestone in Config.RuneMilestones do
		local row = Gui.slab(
			milestones,
			"Milestone",
			UDim2.new(1, -9, 0, if world then 69 else 55),
			UDim2.fromScale(0, 0),
			accent
		)
		row.LayoutOrder = index
		local label = Gui.left(
			Gui.text(
				row,
				milestone.label,
				UDim2.fromScale(0.43, 0.76),
				UDim2.fromScale(0.045, 0.12),
				17,
				true
			)
		)
		local progress =
			ProgressBar.new(row, UDim2.fromScale(0.48, 0.57), UDim2.fromScale(0.48, 0.205))
		local lastTotal = -1
		table.insert(milestoneUpdates, function(total, reduced)
			if lastTotal == total and not reduced then
				return
			end
			lastTotal = total
			local earned = total >= milestone.totalOpened
			label.TextColor3 = if earned then Theme.success else Theme.text
			progress.label.Text = if earned
				then "COMPLETE"
				else BigNum.format(total) .. " / " .. BigNum.format(milestone.totalOpened)
			progress.set(total / milestone.totalOpened, accent, Theme.success, reduced)
		end)
	end

	return function(state)
		local total = state.data.runesOpenedTotal
		indexBonus.Text = "Rune Index: " .. CollectionIndex.detail(state, "runes")
		heading.Text = "MILESTONES  •  " .. BigNum.format(total) .. " OPENED"
		for _, draw in runeUpdates do
			draw(state.data.runes)
		end
		for _, draw in milestoneUpdates do
			draw(total, state.data.settings.reducedEffects)
		end
	end
end

return RunesView
