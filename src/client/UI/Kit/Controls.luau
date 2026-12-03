--!strict
-- Refs 04–05 and 10–11: compact colored actions are 32–38 px high at
-- 1080p, 2 px corner and dark rim. Status color changes with the action.
local Gui = require(script.Parent.Parent.Components.Gui)
local Style = require(script.Parent.Style)

local Controls = {}

export type Action = {
	root: TextButton,
	label: TextLabel,
	setEnabled: (boolean) -> (),
	setColor: (Color3) -> (),
}

function Controls.action(
	parent: Instance,
	caption: string,
	size: UDim2,
	position: UDim2,
	accent: Color3,
	activate: () -> (),
	fontSize: number?
): Action
	local root = Style.button(parent, size, position)
	Style.ribbon(root, accent)
	local border = Gui.stroke(root, accent, 1.5, 0.3)
	local gradient = root:FindFirstChildOfClass("UIGradient")
	local label = Style.text(root, caption, {
		size = UDim2.fromScale(0.92, 0.89),
		position = UDim2.fromScale(0.04, 0.055),
		textSize = fontSize or 21,
	})
	local current = accent
	local enabled = true
	local function paint()
		local tint = if enabled then current else Color3.fromRGB(77, 69, 73)
		if gradient then
			gradient.Color = Style.gradient({
				tint:Lerp(Style.white, 0.47),
				tint,
				tint:Lerp(Style.black, 0.45),
				tint:Lerp(Style.white, 0.1),
				tint:Lerp(Style.black, 0.55),
			})
		end
		border.Color = tint:Lerp(Style.white, 0.5)
		label.TextColor3 = if enabled then Style.white else Color3.fromRGB(172, 164, 170)
		root.Active = enabled
		root.Selectable = enabled
	end
	Style.press(root, function()
		if enabled then
			activate()
		end
	end)
	paint()
	return {
		root = root,
		label = label,
		setEnabled = function(value)
			if enabled ~= value then
				enabled = value
				paint()
			end
		end,
		setColor = function(value)
			if current ~= value then
				current = value
				paint()
			end
		end,
	}
end

return Controls
