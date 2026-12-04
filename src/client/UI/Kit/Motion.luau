--!strict
-- Refs 03–11: keep the diagonal shine inside the button/ribbon's 3 px
-- corners. The white highlight peaks at 28% opacity with clear edges.
local Signal = require(game:GetService("ReplicatedStorage").Shared.Util.Signal)
local StateController = require(script.Parent.Parent.Parent.Controllers.StateController)
local Gui = require(script.Parent.Parent.Components.Gui)
local Scope = require(script.Parent.Parent.Scope)
local Theme = require(script.Parent.Parent.Theme)

local Motion = {}
local SWEEP = TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SPARKLE = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function bindEffect(
	parent: GuiObject,
	reset: () -> (),
	animate: () -> Tween
): (() -> (), () -> ())
	local scope = Scope.new(parent)
	local active: Tween? = nil
	local complete: RBXScriptConnection? = nil
	local reduced: Signal.Connection? = nil
	local function stop()
		if complete then
			complete:Disconnect()
			complete = nil
		end
		if reduced then
			reduced:Disconnect()
			reduced = nil
		end
		if active then
			active:Cancel()
			active = nil
		end
		reset()
	end
	scope.onDestroy(stop)
	return function()
		stop()
		if Theme.reduced() then
			return
		end
		local tween = animate()
		active = tween
		complete = tween.Completed:Once(stop)
		reduced = StateController.changed:Connect(function(state)
			if state.data.settings.reducedEffects then
				stop()
			end
		end)
	end,
		stop
end

function Motion.sweep(parent: GuiObject, peakTransparency: number?): (() -> (), () -> ())
	local wash = Gui.frame(parent, "Shine", UDim2.fromScale(1, 1))
	wash.Visible = false
	Gui.corner(wash, 3)
	wash.BackgroundTransparency = 0
	wash.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 32
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.37, 1),
		NumberSequenceKeypoint.new(0.49, peakTransparency or 0.72),
		NumberSequenceKeypoint.new(0.63, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = wash
	return bindEffect(wash, function()
		wash.Visible = false
	end, function()
		gradient.Offset = Vector2.new(-1.2, 0)
		wash.Visible = true
		return Theme.tween(gradient, SWEEP, { Offset = Vector2.new(1.2, 0) })
	end)
end

function Motion.shine(parent: GuiObject): () -> ()
	local play, stop = Motion.sweep(parent)
	local scope = Scope.new(parent)
	scope.add(parent.MouseEnter:Connect(play))
	scope.add(parent.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			play()
		end
	end))
	return stop
end

function Motion.sparkle(sparkle: GuiObject): (() -> (), () -> ())
	local scale = Gui.scale(sparkle)
	return bindEffect(sparkle, function()
		scale.Scale = 1
	end, function()
		scale.Scale = 0.52
		return Theme.tween(scale, SPARKLE, { Scale = 1 })
	end)
end

return Motion
