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
local Scope = require(script.Parent.Parent.Scope)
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
	dock: boolean?
): TextButton
	local button = Style.button(parent, size, position)
	Style.ribbon(button, color, if dock then 105 else nil)
	local outline = Gui.stroke(button, Style.black, if dock then 2 else 4)
	outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	if dock then
		Gui.stroke(button, color:Lerp(Style.white, 0.43), 1, 0.42)
	end
	Style.press(button, onClick)
	return button
end

function Buttons.bigButton(parent: Instance, props: BigProps): GuiButton
	local button = glossButton(parent, props.color, props.size, props.position, props.onClick, true)
	button.Name = props.label
	Gui.square(button)
	Motion.shine(button)
	local glyph = Glyphs.draw(
		button,
		props.icon,
		UDim2.fromScale(0.69, 0.69),
		UDim2.fromScale(0.155, 0.075),
		nil,
		true
	)
	local function alignGlyph()
		local size = button.Size.X.Offset
		if size > 0 then
			local square = math.max(1, math.round(size * 0.69))
			glyph.Size = UDim2.fromOffset(square, square)
			glyph.Position =
				UDim2.fromOffset(math.round((size - square) / 2), math.round(size * 0.075))
		end
	end
	Scope.new(button).add(button:GetPropertyChangedSignal("Size"):Connect(alignGlyph))
	alignGlyph()
	Style.text(button, props.label, {
		size = UDim2.fromScale(0.95, 0.24),
		position = UDim2.fromScale(0.025, 0.75),
		stroke = 2,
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
		UDim2.fromScale(0.90, 0.21),
		UDim2.fromScale(0.5, 0.95),
		props.onClick
	)
	button.Name = "Buy"
	button.AnchorPoint = Vector2.new(0.5, 1)
	local price = Style.text(button, props.price, {
		size = UDim2.fromScale(0.93, 0.88),
		position = UDim2.fromScale(0.035, 0.06),
		stroke = 2.5,
		textSize = 23,
	})
	if props.robux then
		local icon =
			Glyphs.draw(button, "robux", UDim2.fromScale(0.18, 0.56), UDim2.fromScale(0.30, 0.5))
		icon.AnchorPoint = Vector2.new(0, 0.5)
		local image = icon:FindFirstChildOfClass("ImageLabel")
		local function layoutPrice()
			local visible = price.Text ~= "OWNED"
			icon.Visible = visible
			if not visible then
				price.Position = UDim2.fromScale(0.035, 0.06)
				price.Size = UDim2.fromScale(0.93, 0.88)
				price.TextXAlignment = Enum.TextXAlignment.Center
				return
			end
			local size = button.AbsoluteSize
			local mark = if size.X > 0 then math.min(0.60 * size.Y / size.X, 0.21) else 0.18
			local textWidth = if size.X > 0 and price.TextBounds.X > 0
				then math.min(price.TextBounds.X / size.X, 0.68)
				else 0.34
			local gap = 0.023
			local start = 0.5 - (mark + gap + textWidth) / 2
			icon.Position = UDim2.fromScale(start, 0.5)
			icon.Size = UDim2.fromScale(mark, 0.60)
			price.TextXAlignment = Enum.TextXAlignment.Left
			price.Position = UDim2.fromScale(start + mark + gap, 0.06)
			price.Size = UDim2.fromScale(0.68, 0.88)
		end
		local scope = Scope.new(button)
		scope.add(button:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutPrice))
		scope.add(price:GetPropertyChangedSignal("TextBounds"):Connect(layoutPrice))
		scope.add(price:GetPropertyChangedSignal("Text"):Connect(layoutPrice))
		if image then
			scope.add(price:GetPropertyChangedSignal("TextColor3"):Connect(function()
				image.ImageColor3 = price.TextColor3
			end))
		end
		layoutPrice()
	end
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

local hexAspect = math.sqrt(3) / 2
local function hexLayer(parent: Instance, color: Color3, fraction: number)
	-- The union of three rectangles with four shared hex vertices forms the face.
	for _, angle in { 0, 60, -60 } do
		local part = Gui.frame(
			parent,
			"HexFace",
			UDim2.fromScale(fraction / 2, fraction),
			UDim2.fromScale(0.5, 0.5)
		)
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Rotation = angle
		part.BackgroundTransparency = 0
		part.BackgroundColor3 = color
	end
end

function Buttons.hex(parent: Instance, props: HexProps): GuiButton
	local button = Style.button(
		parent,
		UDim2.fromOffset(props.size, props.size * hexAspect),
		UDim2.fromScale(0, 0)
	)
	button.Name = "Hex"
	button.BackgroundTransparency = 1
	Gui.aspect(button, 1 / hexAspect)
	hexLayer(button, props.color:Lerp(Style.black, 0.28), 1)
	hexLayer(button, props.color:Lerp(Style.black, 0.89), 0.91)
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
