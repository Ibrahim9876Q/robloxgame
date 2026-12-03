--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)
local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)
local Theme = require(script.Parent.Parent.Theme)
local Gui = require(script.Parent.Gui)
local Counter = require(script.Parent.Counter)

local Pill = {}
export type Pill = {
	root: Frame,
	set: (Types.BigNum, Color3, string, boolean?) -> (),
}

function Pill.new(parent: Instance, def: Types.CurrencyDef): Pill
	local root = Gui.slab(parent, def.id, UDim2.new(1, 0, 0, 58), UDim2.fromScale(0, 0), def.color)
	root.LayoutOrder = def.order
	local disk =
		Gui.frame(root, "CurrencyIcon", UDim2.fromOffset(39, 39), UDim2.new(0, 11, 0.5, -19))
	disk.BackgroundColor3 = Color3.new(1, 1, 1)
	Gui.corner(disk, 13)
	local glow = Gui.stroke(disk, def.color, 3, 0.5)
	local gradient = Gui.gradient(disk, def.color, Theme.surface)
	Gui.text(
		disk,
		Theme.glyphs[def.id] or def.icon,
		UDim2.fromScale(1, 0.94),
		UDim2.fromScale(0, 0.01),
		26,
		true
	)
	local name = Gui.left(
		Gui.text(
			root,
			string.upper(def.name),
			UDim2.fromScale(0.7, 0.29),
			UDim2.fromScale(0.26, 0.10),
			12,
			true
		)
	)
	local count = Gui.left(
		Gui.text(root, "0", UDim2.fromScale(0.68, 0.5), UDim2.fromScale(0.26, 0.38), 26, true)
	)
	local rate =
		Gui.text(root, "", UDim2.fromScale(0.32, 0.29), UDim2.fromScale(0.64, 0.52), 12, true)
	rate.TextXAlignment = Enum.TextXAlignment.Right
	local setCount = Counter.bind(count, BigNum.zero())
	local lastAccent: Color3? = nil
	local hasBalance = false

	return {
		root = root,
		set = function(value, accent, rateText, reduced)
			if accent ~= lastAccent then
				lastAccent = accent
				gradient.Color = ColorSequence.new(
					accent:Lerp(Theme.surface, 0.12),
					accent:Lerp(Theme.ink, 0.78)
				)
				glow.Color = accent
				name.TextColor3 = Theme.readable(accent)
				rate.TextColor3 = Theme.readable(accent)
			end
			if rate.Text ~= rateText then
				rate.Text = rateText
				count.Size = UDim2.fromScale(if rateText == "" then 0.68 else 0.41, 0.5)
			end
			setCount(value, reduced or not hasBalance)
			hasBalance = true
		end,
	}
end

return Pill
