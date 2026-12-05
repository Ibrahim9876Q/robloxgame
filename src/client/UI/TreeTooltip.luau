--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)

local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)
local Icons = require(script.Parent.Icons)
local Scope = require(script.Parent.Scope)
local TreeTile = require(script.Parent.TreeTile)
local effectText = require(script.Parent.UpgradeEffectText)

local TreeTooltip = {}
export type View = {
	def: Types.TreeNodeDef,
	state: TreeTile.NodeState,
	accent: Color3,
}

function TreeTooltip.mount(root: Frame): (View?, number, boolean, string?) -> ()
	local frame, paint = Gui.tintedSlab(
		root,
		"TreeDetails",
		UDim2.fromScale(0.285, 0.48),
		UDim2.fromScale(0.985, 0.62),
		Theme.rare,
		false
	)
	frame.AnchorPoint = Vector2.new(1, 0.5)
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(345, 275)
	cap.Parent = frame
	frame.Visible = false

	local heading = Gui.left(
		Gui.text(frame, "", UDim2.fromScale(0.91, 0.14), UDim2.fromScale(0.045, 0.045), 24, true)
	)
	local description =
		Gui.left(Gui.text(frame, "", UDim2.fromScale(0.91, 0.18), UDim2.fromScale(0.045, 0.19), 18))
	local status = Gui.left(
		Gui.text(frame, "", UDim2.fromScale(0.92, 0.16), UDim2.fromScale(0.045, 0.80), 15, true)
	)
	local maxCosts = 0
	for _, def in Config.Trees do
		maxCosts = math.max(maxCosts, #def.costs)
	end
	local rows = table.create(maxCosts)
	for index = 1, maxCosts do
		local height = 0.40 / maxCosts
		local row = Gui.frame(
			frame,
			"Cost",
			UDim2.fromScale(0.91, height),
			UDim2.fromScale(0.045, 0.38 + (index - 1) * height)
		)
		local text = Gui.left(
			Gui.text(row, "", UDim2.fromScale(0.84, 0.90), UDim2.fromScale(0.15, 0.05), 16)
		)
		rows[index] = {
			root = row,
			text = text,
			icon = nil :: Icons.Icon?,
			currency = nil :: Types.CurrencyId?,
		}
	end

	local lastDef: Types.TreeNodeDef? = nil
	local motion: Tween? = nil
	local lastColor: Color3? = nil
	Scope.new(frame).onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)
	return function(view, tier, reduced, confirmation)
		frame.Visible = view ~= nil
		if not view then
			lastDef = nil
			return
		end
		local def, state = view.def, view.state
		local tint = if state.maxed
			then Theme.gold
			elseif state.hidden then Theme.line
			else view.accent
		if lastColor ~= tint then
			lastColor = tint
			paint(tint)
		end
		heading.Text = if state.hidden then "???" else def.name
		heading.TextColor3 = Theme.readable(tint)
		description.Text = if state.hidden
			then "Unlock a linked upgrade to reveal this node."
			else effectText(def.effect, state.level, def.maxLevel)
		status.Text = confirmation or state.status
		status.TextColor3 = if confirmation then Theme.success else Theme.readable(tint)
		for index, row in rows do
			local price = state.prices[index]
			row.root.Visible = price ~= nil
			if price then
				local currency: Types.CurrencyId = price.currency
				local color = Theme.currencyColor(currency, tier)
				if row.currency ~= currency then
					if row.icon then
						row.icon.root:Destroy()
					end
					row.icon = Icons.new(
						row.root,
						currency,
						UDim2.fromScale(0.12, 0.88),
						UDim2.fromScale(0, 0.06),
						color
					)
					row.currency = currency
				end
				if row.icon then
					row.icon.setColor(color)
				end
				row.text.Text = BigNum.format(price.amount)
					.. " "
					.. Theme.currencies[currency].name
				row.text.TextColor3 = Theme.readable(color)
			end
		end
		if def ~= lastDef then
			lastDef = def
			if motion then
				motion:Cancel()
			end
			frame.Position = UDim2.fromScale(if reduced then 0.985 else 1.02, 0.62)
			if not reduced then
				motion = Theme.tween(frame, Theme.soft, { Position = UDim2.fromScale(0.985, 0.62) })
			end
		end
	end
end

return TreeTooltip
