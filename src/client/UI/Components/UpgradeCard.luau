--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)

local Button = require(script.Parent.Button)
local Gui = require(script.Parent.Gui)
local Theme = require(script.Parent.Parent.Theme)

local UpgradeCard = {}

function UpgradeCard.new(parent: Instance, def: Types.UpgradeDef): (Types.ClientState) -> ()
	local currency = Theme.currencies[def.currency]
	local root =
		Gui.slab(parent, def.id, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), currency.color)
	root.LayoutOrder = def.order
	local gem = Gui.text(
		root,
		Theme.glyphs[def.currency],
		UDim2.fromScale(0.15, 0.19),
		UDim2.fromScale(0.035, 0.06),
		27,
		true
	)
	gem.TextColor3 = currency.color
	local name = Gui.left(
		Gui.text(root, def.name, UDim2.fromScale(0.74, 0.19), UDim2.fromScale(0.21, 0.05), 23, true)
	)
	name.TextColor3 = Theme.text
	local level = Gui.left(
		Gui.text(root, "", UDim2.fromScale(0.90, 0.105), UDim2.fromScale(0.055, 0.25), 15, true)
	)
	level.TextColor3 = Theme.muted
	local effect = Gui.left(
		Gui.text(
			root,
			def.description,
			UDim2.fromScale(0.88, 0.19),
			UDim2.fromScale(0.055, 0.36),
			16
		)
	)
	effect.TextYAlignment = Enum.TextYAlignment.Top
	local cost = Gui.left(
		Gui.text(root, "", UDim2.fromScale(0.9, 0.12), UDim2.fromScale(0.055, 0.565), 17, true)
	)
	local function purchase(amount: Types.UpgradeBuyAmount)
		Net.event("BuyUpgrade"):FireServer(def.id, amount)
	end
	local buy = Button.new(
		root,
		"BUY 1",
		UDim2.fromScale(0.42, 0.25),
		UDim2.fromScale(0.055, 0.70),
		currency.color,
		function()
			purchase("one")
		end,
		16
	)
	local max = Button.new(
		root,
		"MAX",
		UDim2.fromScale(0.42, 0.25),
		UDim2.fromScale(0.525, 0.70),
		currency.color,
		function()
			purchase("max")
		end,
		16
	)
	buy.setEnabled(false)
	max.setEnabled(false)
	local shownLevel = -1
	local shownTier = -1
	local nextCost = BigNum.zero()
	return function(state)
		local count = state.data.upgrades[def.id] or 0
		local full = count >= def.maxLevel
		if count ~= shownLevel then
			shownLevel = count
			nextCost = if full then BigNum.zero() else Formulas.upgradeCost(def, count)
			level.Text = "Level: " .. BigNum.format(count) .. "/" .. BigNum.format(def.maxLevel)
			cost.Text = if full
				then "MAX"
				else Theme.glyphs[def.currency] .. "  " .. BigNum.format(nextCost)
			buy.label.Text = if full then "MAX" else "BUY 1"
		end
		if state.stats.essenceTier ~= shownTier then
			shownTier = state.stats.essenceTier
			local tint = Theme.currencyColor(def.currency, shownTier)
			cost.TextColor3 = Theme.readable(tint)
			gem.TextColor3 = tint
			buy.setAccent(tint)
			max.setAccent(tint)
		end
		local affordable = not full and BigNum.gte(state.data.currencies[def.currency], nextCost)
		buy.setEnabled(affordable)
		max.setEnabled(affordable)
	end
end

return UpgradeCard
