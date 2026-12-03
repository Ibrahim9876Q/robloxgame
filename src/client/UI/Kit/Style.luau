--!strict
-- Refs 04–11 at 1920×1080: 2–4 px corners, 1–2 px rim, 2–3 px black text
-- outline. Body RGB (12, 10, 14), 30% transparent, rim RGB (117, 92, 48).
-- Ribbon gloss stops at 0/.12/.49/.52/.88/1. Stripes slant at 36 degrees.
local Gui = require(script.Parent.Parent.Components.Gui)
local Button = require(script.Parent.Parent.Components.Button)
local Theme = require(script.Parent.Parent.Theme)

local Style = {}
Style.white = Color3.fromRGB(255, 255, 255)
Style.black = Color3.fromRGB(11, 8, 10)
Style.fill = Color3.fromRGB(12, 10, 14)
Style.rim = Color3.fromRGB(117, 92, 48)

export type TextProps = {
	size: UDim2,
	position: UDim2,
	colors: { Color3 }?,
	stroke: number?,
	textSize: number?,
	align: Enum.TextXAlignment?,
}

export type PanelProps = { size: UDim2, position: UDim2, border: Color3?, fill: Color3? }
export type DividerProps = { width: UDim, position: UDim2, color: Color3? }

function Style.font(weight: ("Heavy" | "Bold")?): Font
	return if weight == "Bold" then Theme.bold else Theme.display
end

function Style.gradient(colors: { Color3 }): ColorSequence
	if #colors < 2 then
		return ColorSequence.new(colors[1] or Style.white)
	end
	local stops: { ColorSequenceKeypoint } = {}
	for index, color in colors do
		stops[index] = ColorSequenceKeypoint.new((index - 1) / (#colors - 1), color)
	end
	return ColorSequence.new(stops)
end

function Style.text(parent: Instance, text: string, props: TextProps): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = props.size
	label.Position = props.position
	label.FontFace = Theme.display
	label.Text = text
	label.TextScaled = true
	label.TextXAlignment = props.align or Enum.TextXAlignment.Center
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 1
	limit.MaxTextSize = props.textSize or 64
	limit.Parent = label
	local width = props.stroke or 2
	if width > 0 then
		local stroke = Instance.new("UIStroke")
		stroke.Color = Style.black
		stroke.Thickness = width
		stroke.Transparency = 0.15
		stroke.Parent = label
	end
	local colors = props.colors
	if colors then
		label.TextColor3 = Style.white
		local gradient = Instance.new("UIGradient")
		gradient.Color = Style.gradient(colors)
		gradient.Rotation = 90
		gradient.Parent = label
	else
		label.TextColor3 = Style.white
	end
	label.Parent = parent
	return label
end

function Style.panel(parent: Instance, props: PanelProps): Frame
	local panel = Gui.frame(parent, "Panel", props.size, props.position)
	panel.BackgroundColor3 = props.fill or Style.fill
	panel.BackgroundTransparency = 0.3
	Gui.corner(panel, 3)
	Gui.stroke(panel, props.border or Style.rim, 1.5, 0.15)
	return panel
end

function Style.divider(parent: Instance, props: DividerProps): Frame
	local line =
		Gui.frame(parent, "Divider", UDim2.new(props.width, UDim.new(0, 2)), props.position)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	local color = props.color or Style.rim
	line.BackgroundColor3 = color
	line.BackgroundTransparency = 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.86),
		NumberSequenceKeypoint.new(0.2, 0.35),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.8, 0.35),
		NumberSequenceKeypoint.new(1, 0.86),
	})
	fade.Parent = line
	for _, x in { 0.11, 0.5, 0.89 } do
		local size = if x == 0.5 then 6 else 4
		local point =
			Gui.frame(line, "Diamond", UDim2.fromOffset(size, size), UDim2.fromScale(x, 0.5))
		point.AnchorPoint = Vector2.new(0.5, 0.5)
		point.BackgroundColor3 = color
		point.BackgroundTransparency = 0
		point.Rotation = 45
	end
	return line
end

local stripes: { NumberSequenceKeypoint } = { NumberSequenceKeypoint.new(0, 1) }
for index = 0, 3 do
	local first = index / 4 + 0.019
	table.insert(stripes, NumberSequenceKeypoint.new(first, 1))
	table.insert(stripes, NumberSequenceKeypoint.new(first + 0.002, 0.62))
	table.insert(stripes, NumberSequenceKeypoint.new(first + 0.092, 0.85))
	table.insert(stripes, NumberSequenceKeypoint.new(first + 0.094, 1))
end
table.insert(stripes, NumberSequenceKeypoint.new(1, 1))
local stripeSequence = NumberSequence.new(stripes)

function Style.ribbon(object: GuiObject, color: Color3, rotation: number?)
	object.BackgroundColor3 = Style.white
	object.BackgroundTransparency = 0
	Gui.corner(object, 3)
	local gloss = Instance.new("UIGradient")
	gloss.Rotation = rotation or 90
	gloss.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Style.white, 0.67)),
		ColorSequenceKeypoint.new(0.12, color:Lerp(Style.white, 0.3)),
		ColorSequenceKeypoint.new(0.49, color),
		ColorSequenceKeypoint.new(0.52, color:Lerp(Style.black, 0.5)),
		ColorSequenceKeypoint.new(0.88, color:Lerp(Style.white, 0.21)),
		ColorSequenceKeypoint.new(1, color:Lerp(Style.black, 0.52)),
	})
	gloss.Parent = object
	local band = Gui.frame(object, "DiagonalStripes", UDim2.fromScale(1, 1))
	band.BackgroundColor3 = color:Lerp(Style.black, 0.49)
	band.BackgroundTransparency = 0
	Gui.corner(band, 3)
	local pattern = Instance.new("UIGradient")
	pattern.Rotation = 36
	pattern.Transparency = stripeSequence
	pattern.Parent = band
end

local hoverInfo = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local pressInfo = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Style.press(button: GuiButton, onClick: () -> ())
	local scale = Gui.scale(button)
	local hovered = false
	local motion: Tween? = nil
	local function move(target: number, info: TweenInfo)
		if motion then
			motion:Cancel()
		end
		if Theme.reduced() then
			scale.Scale = 1
		else
			motion = Theme.tween(scale, info, { Scale = target })
		end
	end
	button.MouseEnter:Connect(function()
		hovered = true
		move(1.05, hoverInfo)
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		move(1, hoverInfo)
	end)
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			move(0.92, pressInfo)
		end
	end)
	button.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			move(if hovered then 1.05 else 1, hoverInfo)
		end
	end)
	button.Activated:Connect(function()
		Button.playClick()
		onClick()
	end)
	button.Destroying:Connect(function()
		if motion then
			motion:Cancel()
		end
	end)
end

function Style.button(parent: Instance, size: UDim2, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Size = size
	button.Position = position
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = ""
	button.Parent = parent
	return button
end

return Style
