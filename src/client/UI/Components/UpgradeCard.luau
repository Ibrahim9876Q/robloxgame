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
local Icons = require(script.Parent.Parent.Icons)
local Feedback = require(script.Parent.Parent.UpgradeFeedback)
local effectText = require(script.Parent.Parent.UpgradeEffectText)

local UpgradeCard = {}

export type Card = {
	update: (Types.ClientState) -> (),
	purchased: (boolean) -> (),
}

function UpgradeCard.new(parent: Instance, def: Types.UpgradeDef, world: boolean): Card
	local currency = Theme.currencies[def.currency]
	local root, paint = Gui.tintedSlab(
		parent,
		def.id,
		UDim2.fromScale(1, 1),
		UDim2.fromScale(0, 0),
		currency.color,
		false
	)
	root.LayoutOrder = def.order

	local badge =
		Gui.frame(root, "UpgradeIcon", UDim2.fromScale(0.26, 0.40), UDim2.fromScale(0.042, 0.063))
	Gui.square(badge)
	local badgeGradient, badgeRim = Gui.panelFace(badge, currency.color, Theme.ink)
	badgeGradient.Rotation = 111
	local icon = Icons.new(
		badge,
		def.id,
		UDim2.fromScale(0.90, 0.90),
		UDim2.fromScale(0.05, 0.05),
		currency.color
	)

	Gui.left(
		Gui.text(
			root,
			def.name,
			UDim2.fromScale(0.65, if world then 0.25 else 0.22),
			UDim2.fromScale(0.325, if world then 0.042 else 0.058),
			if world then 41 else 24,
			true
		)
	)
	local level = Gui.left(
		Gui.text(
			root,
			"",
			UDim2.fromScale(0.64, if world then 0.15 else 0.13),
			UDim2.fromScale(0.325, if world then 0.291 else 0.30),
			if world then 28 else 17,
			true
		)
	)
	level.TextColor3 = Theme.text
	local effect = Gui.left(
		Gui.text(
			root,
			"",
			UDim2.fromScale(0.90, 0.17),
			UDim2.fromScale(0.055, 0.456),
			if world then 28 else 16,
			true
		)
	)
	effect.Name = "CurrentAndNextEffect"
	local costIcon = Icons.new(
		root,
		def.currency,
		UDim2.fromScale(0.10, 0.109),
		UDim2.fromScale(0.052, 0.626),
		currency.color
	)
	local cost = Gui.left(
		Gui.text(
			root,
			"",
			UDim2.fromScale(0.80, 0.105),
			UDim2.fromScale(0.145, 0.629),
			if world then 33 else 19,
			true
		)
	)
	local function purchase(amount: Types.UpgradeBuyAmount)
		Net.event("BuyUpgrade"):FireServer(def.id, amount)
	end
	local buy = Button.new(
		root,
		"BUY 1",
		UDim2.fromScale(0.42, 0.20),
		UDim2.fromScale(0.055, 0.766),
		currency.color,
		function()
			purchase("one")
		end,
		if world then 33 else 19
	)
	local max = Button.new(
		root,
		"MAX",
		UDim2.fromScale(0.42, 0.20),
		UDim2.fromScale(0.525, 0.766),
		currency.color,
		function()
			purchase("max")
		end,
		if world then 33 else 19
	)
	buy.setEnabled(false)
	max.setEnabled(false)

	local shownLevel = -1
	local shownTier = -1
	local tint = currency.color
	local nextCost = BigNum.zero()
	local celebrate = Feedback.bind(root)

	local function update(state: Types.ClientState)
		local count = math.clamp(state.data.upgrades[def.id] or 0, 0, def.maxLevel)
		local full = count >= def.maxLevel
		if count ~= shownLevel then
			shownLevel = count
			nextCost = if full then BigNum.zero() else Formulas.upgradeCost(def, count)
			level.Text = "Level: " .. BigNum.format(count) .. "/" .. BigNum.format(def.maxLevel)
			effect.Text = effectText(def.effect, count, def.maxLevel)
			cost.Text = if full then "" else BigNum.format(nextCost)
			costIcon.root.Visible = not full
			buy.label.Text = if full then "MAX" else "BUY 1"
			buy.root.Size = UDim2.fromScale(if full then 0.89 else 0.42, 0.20)
			max.root.Visible = not full
		end
		if state.stats.essenceTier ~= shownTier then
			shownTier = state.stats.essenceTier
			tint = Theme.currencyColor(def.currency, shownTier)
			paint(tint)
			local bright = Theme.vivid(tint)
			local readable = bright:Lerp(Theme.text, 0.45)
			cost.TextColor3 = readable
			costIcon.setColor(readable)
			icon.setColor(readable)
			badgeRim.Color = Theme.ink:Lerp(bright, 0.53)
			badgeGradient.Color =
				ColorSequence.new(bright:Lerp(Theme.ink, 0.53), bright:Lerp(Theme.ink, 0.91))
			buy.setAccent(tint)
			max.setAccent(tint)
		end
		local affordable = not full and BigNum.gte(state.data.currencies[def.currency], nextCost)
		buy.setEnabled(affordable)
		max.setEnabled(affordable)
	end

	return {
		update = update,
		purchased = function(reduced)
			celebrate(tint, reduced)
		end,
	}
end

return UpgradeCard
