--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)
local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)
local Theme = require(script.Parent.Parent.Theme)
local Gui = require(script.Parent.Gui)
local Counter = require(script.Parent.Counter)
local Icons = require(script.Parent.Parent.Icons)

local Pill = {}
export type Pill = {
	root: Frame,
	set: (Types.BigNum, Color3, string, boolean?) -> (),
}

function Pill.new(parent: Instance, def: Types.CurrencyDef): Pill
	local root, plate, gradient, edge =
		Gui.slab(parent, def.id, UDim2.new(1, 0, 0, 58), UDim2.fromScale(0, 0), def.color)
	local shape = plate:FindFirstChildOfClass("UICorner")
	if shape then
		shape.CornerRadius = UDim.new(0.5, 0)
	end
	edge.Transparency = 0.08
	root.LayoutOrder = def.order
	local disk =
		Gui.frame(root, "CurrencyIcon", UDim2.fromScale(0.17, 0.75), UDim2.fromScale(0.80, 0.125))
	Gui.square(disk)
	disk.BackgroundColor3 = Color3.new(1, 1, 1)
	Gui.corner(disk, 13)
	local glow = Gui.stroke(disk, def.color, 3, 0.5)
	local iconGradient = Gui.gradient(disk, def.color, Theme.ink)
	local icon = Icons.new(
		disk,
		def.id,
		UDim2.fromScale(0.83, 0.83),
		UDim2.fromScale(0.085, 0.085),
		def.color
	)
	local name = Gui.left(
		Gui.text(
			root,
			string.upper(def.name),
			UDim2.fromScale(0.67, 0.29),
			UDim2.fromScale(0.085, 0.10),
			Theme.typeSize.caption,
			true
		)
	)
	local count = Gui.left(
		Gui.text(
			root,
			"0",
			UDim2.fromScale(0.68, 0.5),
			UDim2.fromScale(0.085, 0.38),
			Theme.typeSize.value,
			true
		)
	)
	local rate =
		Gui.text(root, "", UDim2.fromScale(0.24, 0.29), UDim2.fromScale(0.53, 0.52), 12, true)
	rate.TextXAlignment = Enum.TextXAlignment.Right
	local setCount = Counter.bind(count, BigNum.zero())
	local lastAccent: Color3? = nil
	local hasBalance = false

	return {
		root = root,
		set = function(value, accent, rateText, reduced)
			if accent ~= lastAccent then
				lastAccent = accent
				local vivid = Theme.vivid(accent)
				gradient.Color = ColorSequence.new(vivid:Lerp(Theme.raised, 0.68), Theme.ink)
				edge.Color = Theme.readable(vivid)
				icon.setColor(Theme.readable(vivid))
				iconGradient.Color =
					ColorSequence.new(vivid:Lerp(Theme.ink, 0.48), vivid:Lerp(Theme.ink, 0.87))
				glow.Color = vivid:Lerp(Theme.text, 0.5)
				name.TextColor3 = Theme.readable(vivid)
				count.TextColor3 = Theme.readable(vivid)
				rate.TextColor3 = Theme.muted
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
