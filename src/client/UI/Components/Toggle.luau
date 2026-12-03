--!strict
local Button = require(script.Parent.Button)
local Gui = require(script.Parent.Gui)
local Theme = require(script.Parent.Parent.Theme)

local Toggle = {}
export type Toggle = {
	root: Frame,
	set: (boolean, boolean?) -> (),
}

function Toggle.new(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	change: (boolean) -> ()
): Toggle
	local root = Gui.slab(parent, name, size, position, Theme.line)
	Gui.left(Gui.text(root, name, UDim2.fromScale(0.61, 0.8), UDim2.fromScale(0.04, 0.1), 21, true))
	local on = false
	local switch = Button.new(
		root,
		"OFF",
		UDim2.fromScale(0.28, 0.7),
		UDim2.fromScale(0.68, 0.12),
		Theme.line,
		function()
			change(not on)
		end,
		17
	)
	return {
		root = root,
		set = function(value, enabled)
			on = value
			switch.label.Text = if value then "ON" else "OFF"
			switch.setAccent(if value then Theme.success else Theme.line)
			switch.setEnabled(enabled ~= false)
		end,
	}
end

return Toggle
