--!strict
local Gui = require(script.Parent.Gui)
local Button = require(script.Parent.Button)
local Theme = require(script.Parent.Parent.Theme)

local Tabs = {}
export type Entry = { id: string, name: string, accent: Color3 }

function Tabs.new(
	parent: Frame,
	entries: { Entry },
	onSelect: (string) -> ()
): (string, { [string]: boolean }) -> ()
	local layout = Gui.list(parent, 6, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local buttons: { [string]: Button.Button } = {}
	for index, entry in entries do
		local button = Button.new(
			parent,
			entry.name,
			UDim2.fromScale(0.18, 0.9),
			UDim2.fromScale(0, 0),
			entry.accent,
			function()
				onSelect(entry.id)
			end,
			16
		)
		button.root.LayoutOrder = index
		buttons[entry.id] = button
	end
	return function(selected, shown)
		local count = 0
		for _, entry in entries do
			if shown[entry.id] then
				count += 1
			end
		end
		for _, entry in entries do
			local button = buttons[entry.id]
			button.root.Visible = shown[entry.id] == true
			button.root.Size = UDim2.new(1 / math.max(count, 1), -6, 0.9, 0)
			button.setAccent(if selected == entry.id then entry.accent else Theme.line)
		end
	end
end

return Tabs
