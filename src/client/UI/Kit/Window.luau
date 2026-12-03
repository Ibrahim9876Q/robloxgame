--!strict
-- Refs 04–11 and phase 9 capture-03–07: at 1080p window ~936×586 px,
-- ribbon ~850×62 px, X ~62 px square, 15 px separation from body.
-- Title ~48 px with 3 px charcoal outline; left icon ~45 px. Header has
-- 3 px corners, 1 px pale accent rim and a 20 px white end sparkle.
-- Body RGB (12, 10, 14), brown-gold rim RGB (117, 92, 48), 2 px.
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
local fadeIn = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local fadeOut = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

function Window.new(name: string, props: Props): Window
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.48)
	root.Size = props.size
	root.Visible = false
	local layer = Instance.new("CanvasGroup")
	layer.Name = "Window"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.AnchorPoint = Vector2.new(0.5, 0.5)
	layer.Position = UDim2.fromScale(0.5, 0.5)
	layer.Parent = root
	local zoom = Gui.scale(layer)

	local body = Style.panel(layer, {
		size = UDim2.fromScale(0.982, 0.84),
		position = UDim2.fromScale(0.009, 0.145),
		border = Style.rim:Lerp(props.color, 0.18),
	})
	body.Name = "Body"
	body.BackgroundColor3 = Style.fill:Lerp(props.color, 0.025)
	body.BackgroundTransparency = 0.13
	body.Active = true

	local header =
		Gui.frame(layer, "Ribbon", UDim2.fromScale(0.902, 0.104), UDim2.fromScale(0.008, 0.016))
	Style.ribbon(header, props.color, 90)
	Gui.stroke(header, Style.black, 2)
	Gui.stroke(header, props.color:Lerp(Style.white, 0.68), 1, 0.4)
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
	local fade: Tween? = nil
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
		if fade then
			fade:Cancel()
			fade = nil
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
		scaleMotion = Theme.tween(zoom, fadeOut, { Scale = 0.94 })
		local exit = Theme.tween(layer, fadeOut, { GroupTransparency = 1 })
		fade = exit
		completed = exit.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and closing then
				finish()
			end
		end)
	end

	local button = Buttons.closeButton(layer, close)
	local function fit()
		local size = root.AbsoluteSize
		local compact = size.Y > 0 and size.Y < 385 and size.X > 0
		local square = if compact then math.clamp(41 / size.X, 0.069, 0.145) else 0.069
		local height = if compact then math.clamp(41 / size.Y, 0.104, 0.22) else 0.104
		local bodyTop = height + 0.041
		header.Size = UDim2.fromScale(0.971 - square, height)
		button.Size = UDim2.fromScale(square, height)
		button.Position = UDim2.fromScale(0.994 - square, 0.016)
		icon.Size = UDim2.fromScale(square, height + 0.008)
		title.Size = UDim2.fromScale(0.74, height + 0.016)
		title.Position = UDim2.fromScale(0.028 + square, 0)
		body.Position = UDim2.fromScale(0.009, bodyTop)
		body.Size = UDim2.fromScale(0.982, 0.985 - bodyTop)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()

	local function open()
		stop()
		closing = false
		root.Visible = true
		local reduced = Theme.reduced()
		zoom.Scale = if reduced then 1 else 0.9
		layer.GroupTransparency = if reduced then 0 else 1
		if not reduced then
			scaleMotion = Theme.tween(zoom, popIn, { Scale = 1 })
			fade = Theme.tween(layer, fadeIn, { GroupTransparency = 0 })
			playSparkle()
		end
	end
	return { root = root, body = body, open = open, close = close, onClosed = onClosed }
end

return Window
