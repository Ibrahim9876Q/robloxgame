--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Theme = require(script.Parent.Theme)
local Catalog = require(script.Parent.RuneCatalog)

local RarityView = {}

local function card(parent: Frame, side: string, x: number): (Types.TitleDef?, number?) -> ()
	local panel, tint = Gui.tintedSlab(
		parent,
		side,
		UDim2.fromScale(0.415, 0.72),
		UDim2.fromScale(x, 0.015),
		Theme.rare,
		true
	)
	local heading =
		Gui.text(panel, side, UDim2.fromScale(0.92, 0.15), UDim2.fromScale(0.04, 0.055), 54, true)
	heading.TextColor3 = Theme.muted
	local name =
		Gui.text(panel, "", UDim2.fromScale(0.92, 0.25), UDim2.fromScale(0.04, 0.23), 80, true)
	local rank =
		Gui.text(panel, "", UDim2.fromScale(0.92, 0.14), UDim2.fromScale(0.04, 0.51), 50, true)
	local bonus =
		Gui.text(panel, "", UDim2.fromScale(0.92, 0.22), UDim2.fromScale(0.04, 0.70), 61, true)
	return function(def, rarity)
		local color = if def then def.primary:Lerp(def.secondary, 0.30) else Theme.line
		tint(color)
		name.TextColor3 = Theme.readable(color)
		name.Text = if def
			then def.name
			elseif side == "CURRENT" then "No title yet"
			else "Highest rank reached"
		rank.Text = if def and rarity
			then "#" .. rarity .. "   ·   " .. Catalog.odds(def.chance) .. " base"
			else ""
		bonus.Text = if def then "x" .. BigNum.format(def.essenceMult) .. " Essence" else ""
	end
end

function RarityView.new(parent: Frame): (Types.ClientState) -> ()
	local current = card(parent, "CURRENT", 0.016)
	local nextCard = card(parent, "NEXT", 0.569)
	local arrow = Gui.text(
		parent,
		"→",
		UDim2.fromScale(0.125, 0.34),
		UDim2.fromScale(0.438, 0.18),
		107,
		true
	)
	arrow.TextColor3 = Theme.rare
	local bar =
		Gui.frame(parent, "RollStats", UDim2.fromScale(0.97, 0.18), UDim2.fromScale(0.015, 0.79))
	bar.BackgroundColor3 = Theme.raised
	Gui.corner(bar, 15)
	Gui.stroke(bar, Theme.rare, 2, 0.54)
	local luck = Gui.text(bar, "", UDim2.fromScale(0.33, 1), UDim2.fromScale(0, 0), 48, true)
	luck.TextColor3 = Theme.success
	local speed = Gui.text(bar, "", UDim2.fromScale(0.34, 1), UDim2.fromScale(0.33, 0), 48, true)
	speed.TextColor3 = Theme.readable(Color3.fromRGB(92, 199, 255))
	local bulk =
		Gui.text(bar, "1 Bulk", UDim2.fromScale(0.33, 1), UDim2.fromScale(0.67, 0), 48, true)
	bulk.TextColor3 = Theme.rare
	local lastRank: number? = nil
	local lastLuck, lastInterval = 0, 0
	return function(state)
		if lastRank ~= state.data.bestTitleRank then
			local ranks = Formulas.rarityBoard(state.data)
			current(ranks.current, ranks.currentRank)
			nextCard(ranks.next, ranks.nextRank)
			lastRank = ranks.currentRank
		end
		if lastLuck ~= state.stats.titleLuck then
			lastLuck = state.stats.titleLuck
			luck.Text = "x" .. BigNum.format(lastLuck) .. " Luck"
		end
		if lastInterval ~= state.stats.titleRollCooldown then
			lastInterval = state.stats.titleRollCooldown
			speed.Text = BigNum.format(1 / lastInterval) .. "/s Speed"
		end
	end
end

return RarityView
