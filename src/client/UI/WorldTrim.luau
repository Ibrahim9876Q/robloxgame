--!strict
local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local Gui = require(script.Parent.Components.Gui)

local WorldTrim = {}
local ORBIT = TweenInfo.new(4.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1)
local SHIMMER =
	TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 1.0)

function WorldTrim.mount(frame: Frame, accent: Color3): (boolean) -> ()
	Gui.corner(frame, 2)
	local outline = Gui.stroke(frame, Theme.text, 3, 0.06)
	local edge = Gui.gradient(outline, accent, Theme.text, 0)
	edge.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.20, 1),
		NumberSequenceKeypoint.new(0.42, 0.84),
		NumberSequenceKeypoint.new(0.50, 0.02),
		NumberSequenceKeypoint.new(0.57, 0.78),
		NumberSequenceKeypoint.new(0.86, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	outline.Enabled = false

	local header = frame:FindFirstChild("Header")
	local glaze: UIGradient? = nil
	if header and header:IsA("Frame") then
		local layer = Gui.frame(header, "Shimmer", UDim2.fromScale(1, 1))
		layer.BackgroundColor3 = Theme.text
		layer.BackgroundTransparency = 0
		Gui.corner(layer, 2)
		local gradient = Gui.gradient(layer, Theme.text, Theme.text, 24)
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.39, 1),
			NumberSequenceKeypoint.new(0.5, 0.76),
			NumberSequenceKeypoint.new(0.62, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Offset = Vector2.new(-1.35, 0)
		glaze = gradient
	end

	local motion: Tween? = nil
	local sheen: Tween? = nil
	local active = false
	local function setMotion(enabled: boolean)
		if active == enabled then
			return
		end
		active = enabled
		outline.Enabled = enabled
		if motion then
			motion:Cancel()
		end
		if sheen then
			sheen:Cancel()
		end
		if glaze then
			glaze.Offset = Vector2.new(-1.35, 0)
		end
		if enabled then
			edge.Rotation = 0
			motion = Theme.tween(edge, ORBIT, { Rotation = 360 })
			if glaze then
				sheen = Theme.tween(glaze, SHIMMER, { Offset = Vector2.new(1.35, 0) })
			end
		end
	end

	Scope.new(frame).onDestroy(function()
		setMotion(false)
	end)
	return setMotion
end

return WorldTrim
