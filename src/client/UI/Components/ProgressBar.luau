--!strict
local Theme = require(script.Parent.Parent.Theme)
local Gui = require(script.Parent.Gui)
local Scope = require(script.Parent.Parent.Scope)

local ProgressBar = {}
export type ProgressBar = {
	root: Frame,
	label: TextLabel,
	set: (number, Color3, Color3, boolean?) -> (),
}

function ProgressBar.new(parent: Instance, size: UDim2, position: UDim2): ProgressBar
	local root = Gui.frame(parent, "Progress", size, position)
	root.BackgroundColor3 = Theme.ink
	Gui.corner(root, 10)
	Gui.stroke(root, Theme.line, 2, 0.3)
	local fill = Gui.frame(root, "Fill", UDim2.fromScale(0, 1))
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	Gui.corner(fill, 10)
	local gradient = Gui.gradient(fill, Theme.success, Theme.surface, 12)
	local label =
		Gui.text(root, "", UDim2.fromScale(0.95, 0.96), UDim2.fromScale(0.025, 0.02), 17, true)
	label.TextStrokeTransparency = 0.32
	local lastFraction = 0
	local lastAccent: Color3? = nil
	local lastEdge: Color3? = nil
	local tween: Tween? = nil
	Scope.new(root).onDestroy(function()
		if tween then
			tween:Cancel()
		end
	end)

	return {
		root = root,
		label = label,
		set = function(fraction, accent, edge, instant)
			fraction = math.clamp(fraction, 0, 1)
			if lastAccent ~= accent or lastEdge ~= edge then
				lastAccent, lastEdge = accent, edge
				gradient.Color =
					ColorSequence.new(accent:Lerp(Theme.ink, 0.4), edge:Lerp(Theme.ink, 0.48))
			end
			if fraction == lastFraction and not instant then
				return
			end
			lastFraction = fraction
			if tween then
				tween:Cancel()
			end
			local sizeGoal = UDim2.fromScale(fraction, 1)
			if instant then
				fill.Size = sizeGoal
			else
				tween = Theme.tween(fill, Theme.soft, { Size = sizeGoal })
			end
		end,
	}
end

return ProgressBar
