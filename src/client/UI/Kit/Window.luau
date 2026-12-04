--!strict
-- The ribbon and square close button share a pixel-aligned row above the body.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Gui = require(script.Parent.Parent.Components.Gui)
local Scope = require(script.Parent.Parent.Scope)
local Theme = require(script.Parent.Parent.Theme)
local Style = require(script.Parent.Style)
local Glyphs = require(script.Parent.Glyphs)
local Buttons = require(script.Parent.Buttons)
local Motion = require(script.Parent.Motion)

export type Props = { title: string, icon: string, color: Color3, size: UDim2 }
export type Window = {
	root: Frame,
	body: Frame,
	open: () -> (),
	close: () -> (),
	onClosed: Signal.Signal<>,
}

local Window = {}
local popIn = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local popOut = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

function Window.new(name: string, props: Props): Window
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.48)
	root.Size = props.size
	root.Visible = false
	local layer = Gui.frame(root, "Window", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	layer.AnchorPoint = Vector2.new(0.5, 0.5)
	local zoom = Gui.scale(layer)

	local body = Style.panel(layer, {
		size = UDim2.fromScale(0.982, 0.84),
		position = UDim2.fromScale(0.009, 0.145),
		border = Style.rim:Lerp(props.color, 0.55),
		fill = Style.fill:Lerp(props.color, 0.035),
	})
	body.Name = "Body"
	body.Active = true

	local header =
		Gui.frame(layer, "Ribbon", UDim2.fromScale(0.902, 0.104), UDim2.fromScale(0.008, 0.016))
	Style.ribbon(header, props.color, 90)
	Gui.stroke(header, Style.black, 4).BorderStrokePosition = Enum.BorderStrokePosition.Inner
	header.Active = true
	local stopShine = Motion.shine(header)
	local icon =
		Glyphs.draw(layer, props.icon, UDim2.fromScale(0.069, 0.112), UDim2.fromScale(0.026, 0.004))
	local title = Style.text(layer, props.title, {
		size = UDim2.fromScale(0.74, 0.12),
		position = UDim2.fromScale(0.097, 0),
		align = Enum.TextXAlignment.Left,
		stroke = 3,
		textSize = 54,
	})
	local sparkle =
		Glyphs.draw(header, "sparkle", UDim2.fromScale(0.043, 0.45), UDim2.fromScale(0.985, 0.5))
	sparkle.AnchorPoint = Vector2.new(1, 0.5)
	local playSparkle, stopSparkle = Motion.sparkle(sparkle)

	local onClosed: Signal.Signal<> = Signal.new()
	local scaleMotion: Tween? = nil
	local completed: RBXScriptConnection? = nil
	local closing = false
	local scope = Scope.new(root)
	local function stop()
		stopShine()
		stopSparkle()
		if completed then
			completed:Disconnect()
			completed = nil
		end
		if scaleMotion then
			scaleMotion:Cancel()
			scaleMotion = nil
		end
	end
	scope.onDestroy(function()
		stop()
		onClosed:DisconnectAll()
	end)

	local function finish()
		root.Visible = false
		closing = false
		onClosed:Fire()
	end

	local function close()
		if not root.Visible or closing then
			return
		end
		stop()
		if Theme.reduced() then
			finish()
			return
		end
		closing = true
		local exit = Theme.tween(zoom, popOut, { Scale = 0.94 })
		scaleMotion = exit
		completed = exit.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and closing then
				finish()
			end
		end)
	end

	local button = Buttons.closeButton(layer, close)
	local function fit()
		local size = root.AbsoluteSize
		local width, height = math.round(size.X), math.round(size.Y)
		if width <= 0 or height <= 0 then
			return
		end
		local edge = math.max(4, math.round(height * 0.011))
		local bar = math.clamp(math.round(height * 0.107), 38, 70)
		local bodyTop = edge * 2 + bar
		header.Position = UDim2.fromOffset(edge, edge)
		header.Size = UDim2.fromOffset(width - bar - edge * 3, bar)
		button.Size = UDim2.fromOffset(bar, bar)
		button.Position = UDim2.fromOffset(width - edge - bar, edge)
		icon.Size = UDim2.fromOffset(bar - edge * 2, bar - edge)
		icon.Position = UDim2.fromOffset(edge * 3, edge + math.round(edge / 2))
		title.Size = UDim2.fromOffset(math.round(width * 0.65), bar)
		title.Position = UDim2.fromOffset(bar + edge * 2, edge)
		body.Position = UDim2.fromOffset(edge, bodyTop)
		body.Size = UDim2.fromOffset(width - edge * 2, height - bodyTop - edge)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()

	local function open()
		stop()
		closing = false
		root.Visible = true
		local reduced = Theme.reduced()
		zoom.Scale = if reduced then 1 else 0.9
		if not reduced then
			scaleMotion = Theme.tween(zoom, popIn, { Scale = 1 })
			playSparkle()
		end
	end
	return { root = root, body = body, open = open, close = close, onClosed = onClosed }
end

return Window
