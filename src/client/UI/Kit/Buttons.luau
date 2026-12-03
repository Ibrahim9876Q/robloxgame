--!strict
-- Ref 03: bottom tile 88–100 px square, gap 10 px, 2–3 px black
-- border, 3 px radius. Icon fills ~68% of height, caption 18 px.
-- Refs 04–09: red X 52×52 px, green buy ~154×37 px, tab ~210×42.
-- Buy RGB (112, 220, 35), red RGB (198, 41, 46). Stops and stripes in Style.
-- Refs 12–13: hex ~64×56, dark tinted fill, ~2 px accent rim, 9 px count.
local Gui = require(script.Parent.Parent.Components.Gui)
local Glyphs = require(script.Parent.Glyphs)
local Style = require(script.Parent.Style)
local Palette = require(script.Parent.Palette)
local Motion = require(script.Parent.Motion)
local Buttons = {}

export type BigProps = {
	label: string,
	icon: string,
	color: Color3,
	size: UDim2,
	position: UDim2,
	onClick: () -> (),
}
export type TabProps = { label: string, color: Color3, onClick: () -> () }
export type BuyProps = { price: string, robux: boolean, onClick: () -> () }
export type HexProps = { icon: string, color: Color3, label: string, maxed: boolean, size: number }

local function glossButton(
	parent: Instance,
	color: Color3,
	size: UDim2,
	position: UDim2,
	onClick: () -> (),
	rotation: number?
): TextButton
	local button = Style.button(parent, size, position)
	Style.ribbon(button, color, rotation)
	Gui.stroke(button, Style.black, 2.5)
	Gui.stroke(button, color:Lerp(Style.white, 0.43), 1, 0.42)
	Style.press(button, onClick)
	return button
end

function Buttons.bigButton(parent: Instance, props: BigProps): GuiButton
	local button = glossButton(parent, props.color, props.size, props.position, props.onClick, 105)
	button.Name = props.label
	Gui.square(button)
	Motion.shine(button)
	Glyphs.draw(button, props.icon, UDim2.fromScale(0.76, 0.69), UDim2.fromScale(0.155, 0.09))
	Style.text(button, props.label, {
		size = UDim2.fromScale(0.95, 0.24),
		position = UDim2.fromScale(0.025, 0.75),
		stroke = 2.5,
		textSize = 21,
	})
	return button
end

function Buttons.tab(parent: Instance, props: TabProps): GuiButton
	local button = glossButton(
		parent,
		props.color,
		UDim2.fromScale(0.23, 1),
		UDim2.fromScale(0, 0),
		props.onClick
	)
	button.Name = props.label
	Style.text(button, props.label, {
		size = UDim2.fromScale(0.92, 0.88),
		position = UDim2.fromScale(0.04, 0.06),
		stroke = 2.5,
		textSize = 25,
	})
	return button
end

function Buttons.buyButton(parent: Instance, props: BuyProps): GuiButton
	local button = glossButton(
		parent,
		Color3.fromRGB(112, 220, 35),
		UDim2.fromScale(0.66, 0.18),
		UDim2.fromScale(0.5, 0.92),
		props.onClick
	)
	button.Name = "Buy"
	button.AnchorPoint = Vector2.new(0.5, 1)
	local prefix = if props.robux then "⬡ " else ""
	Style.text(button, prefix .. props.price, {
		size = UDim2.fromScale(0.93, 0.88),
		position = UDim2.fromScale(0.035, 0.06),
		stroke = 2.5,
		textSize = 23,
	})
	return button
end

function Buttons.closeButton(parent: Instance, onClick: () -> ()): GuiButton
	local button =
		glossButton(parent, Palette.advanced, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), onClick)
	button.Name = "Close"
	Gui.square(button)
	Style.text(button, "×", {
		size = UDim2.fromScale(0.86, 0.96),
		position = UDim2.fromScale(0.07, 0.02),
		stroke = 3,
		textSize = 41,
	})
	return button
end

function Buttons.hex(parent: Instance, props: HexProps): GuiButton
	local button = Style.button(
		parent,
		UDim2.fromOffset(props.size, props.size * math.sqrt(3) / 2),
		UDim2.fromScale(0, 0)
	)
	button.Name = "Hex"
	button.BackgroundTransparency = 1
	Gui.aspect(button, 2 / math.sqrt(3))
	local hex = Style.text(button, "⬢", {
		size = UDim2.fromScale(1.19, 1.33),
		position = UDim2.fromScale(-0.095, -0.165),
		stroke = 1.6,
		textSize = math.ceil(props.size * 1.5),
		colors = { props.color:Lerp(Style.black, 0.93), props.color:Lerp(Style.black, 0.75) },
	})
	hex.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	local stroke = hex:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = props.color
		stroke.Transparency = 0.26
	end
	Glyphs.draw(
		button,
		props.icon,
		UDim2.fromScale(0.51, 0.59),
		UDim2.fromScale(0.245, 0.12),
		if props.maxed then props.color:Lerp(Style.black, 0.55) else props.color
	)
	Style.text(button, props.label, {
		size = UDim2.fromScale(0.78, 0.20),
		position = UDim2.fromScale(0.11, 0.71),
		stroke = 1.2,
		textSize = 12,
	})
	if props.maxed then
		Style.text(button, "MAX", {
			size = UDim2.fromScale(0.76, 0.24),
			position = UDim2.fromScale(0.12, 0.34),
			stroke = 1.5,
			textSize = 14,
		})
	end
	return button
end

return Buttons
