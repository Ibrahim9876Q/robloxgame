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

function ProgressBar.new(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	maxText: number?
): ProgressBar
	local root = Gui.frame(parent, "Progress", size, position)
	root.BackgroundColor3 = Theme.ink
	root.BackgroundTransparency = 0.16
	Gui.corner(root, 10)
	Gui.stroke(root, Theme.line, 2, 0.3)
	local fill = Gui.frame(root, "Fill", UDim2.fromScale(0, 1))
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	Gui.corner(fill, 10)
	local gradient = Gui.gradient(fill, Theme.success, Theme.surface, 12)
	local glow = Gui.stroke(fill, Theme.success, 3, 0.75)
	local shine = Gui.frame(fill, "Shimmer", UDim2.fromScale(1, 1))
	shine.BackgroundColor3 = Theme.text
	Gui.corner(shine, 10)
	local sweep = Gui.gradient(shine, Theme.text, Theme.text, 14)
	sweep.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0.73),
		NumberSequenceKeypoint.new(0.65, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	sweep.Offset = Vector2.new(-1.2, 0)
	fill.Visible = false
	local label = Gui.text(
		root,
		"",
		UDim2.fromScale(0.95, 0.96),
		UDim2.fromScale(0.025, 0.02),
		maxText or 17,
		true
	)
	label.TextStrokeTransparency = 0.32
	local lastFraction = 0
	local lastAccent: Color3? = nil
	local lastEdge: Color3? = nil
	local tween: Tween? = nil
	local shimmer: Tween? = nil
	local nextShimmer = 0
	Scope.new(root).onDestroy(function()
		if tween then
			tween:Cancel()
		end
		if shimmer then
			shimmer:Cancel()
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
					ColorSequence.new(accent:Lerp(Theme.ink, 0.53), edge:Lerp(Theme.ink, 0.22))
				glow.Color = edge
			end
			if instant then
				if shimmer then
					shimmer:Cancel()
					shimmer = nil
				end
				sweep.Offset = Vector2.new(-1.2, 0)
			elseif fraction > 0 and os.clock() >= nextShimmer then
				nextShimmer = os.clock() + 3.1
				sweep.Offset = Vector2.new(-1.2, 0)
				shimmer = Theme.tween(sweep, TweenInfo.new(1.2), { Offset = Vector2.new(1.2, 0) })
			end
			if fraction == lastFraction and not instant then
				return
			end
			lastFraction = fraction
			fill.Visible = fraction > 0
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
