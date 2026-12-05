--!strict
local Gui = require(script.Parent.Components.Gui)
local Style = require(script.Parent.Kit.Style)
local Motion = require(script.Parent.Kit.Motion)
local Art = require(script.Parent.ShopArt)
local Scope = require(script.Parent.Scope)

local Cards = {}
export type Currency = "Robux" | "Tokens"
export type Price = (Currency, string, boolean, boolean?) -> ()
export type Item = {
	name: string,
	description: string,
	icon: string,
	color: Color3,
	badge: string?,
}

local WHITE = Color3.fromRGB(253, 246, 255)
local INK = Color3.fromRGB(20, 9, 42)
local MUTE = Color3.fromRGB(212, 197, 246)
local GREEN = Color3.fromRGB(110, 249, 89)
local GOLD = Color3.fromRGB(255, 226, 143)
local PURPLE = Color3.fromRGB(159, 114, 255)
local FONT = Font.new(
	"rbxasset://fonts/families/GothamSSm.json",
	Enum.FontWeight.Heavy,
	Enum.FontStyle.Italic
)
Cards.white, Cards.ink, Cards.mute, Cards.gold, Cards.purple = WHITE, INK, MUTE, GOLD, PURPLE

function Cards.round(frame: GuiObject, radius: number)
	Gui.corner(frame, 0).CornerRadius = UDim.new(0, radius)
end

function Cards.fill(frame: GuiObject, top: Color3, bottom: Color3, rotation: number?)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BackgroundTransparency = 0
	return Gui.gradient(frame, top, bottom, rotation or 90)
end

function Cards.label(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	maxSize: number,
	headline: boolean?,
	left: boolean?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size, label.Position = size, position
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = if headline then WHITE else MUTE
	label.FontFace = if headline then FONT else Font.fromEnum(Enum.Font.GothamMedium)
	label.TextWrapped = true
	label.TextScaled = true
	label.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 8
	limit.MaxTextSize = maxSize
	limit.Parent = label
	label.Parent = parent
	return label
end

function Cards.button(parent: Instance, size: UDim2, position: UDim2, pressed: () -> ()): TextButton
	local button = Style.button(parent, size, position)
	Cards.round(button, 11)
	Style.press(button, pressed)
	return button
end

function Cards.amount(amount: number): string
	local backwards = string.format("%.0f", amount):reverse():gsub("(%d%d%d)", "%1,")
	return (backwards:reverse():gsub("^,", ""))
end

function Cards.oddsLink(parent: Frame, size: UDim2, position: UDim2, open: () -> (), left: boolean?)
	local link = Style.button(parent, size, position)
	link.Name = "RuneOddsLink"
	link.BackgroundTransparency = 1
	link.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	link.TextColor3 = Color3.fromRGB(231, 255, 246)
	link.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	link.RichText = true
	link.Text = "<u>View Rune Odds</u>"
	link.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 8
	limit.MaxTextSize = 13
	limit.Parent = link
	Style.press(link, open)
end

function Cards.price(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	onClick: () -> ()
): (TextButton, Price)
	local button = Cards.button(parent, size, position, onClick)
	button.Name = "Purchase"
	local gradient = Cards.fill(button, GREEN, Color3.fromRGB(38, 179, 56))
	local outline = Gui.stroke(button, Color3.fromRGB(18, 103, 38), 3)
	outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	Motion.shine(button)

	local value = Cards.label(
		button,
		"",
		UDim2.fromScale(0.60, 0.82),
		UDim2.fromScale(0.32, 0.09),
		24,
		true,
		true
	)
	value.TextWrapped = false
	value.TextScaled = true
	local iconSize = UDim2.fromScale(0.19, 0.52)
	local mark: Frame? = nil
	local markedCurrency: Currency? = nil
	return button,
		function(currency, price, enabled, showCurrency)
			local withIcon = showCurrency ~= false
			local tokens = currency == "Tokens"
			local top = if tokens then GOLD else GREEN
			local bottom = if tokens
				then Color3.fromRGB(255, 167, 48)
				else Color3.fromRGB(39, 181, 53)
			gradient.Color = ColorSequence.new(top, bottom)
			outline.Color = if tokens
				then Color3.fromRGB(151, 78, 23)
				else Color3.fromRGB(15, 103, 40)
			button.Interactable, button.Selectable = enabled, enabled
			button.BackgroundColor3 = if enabled
				then Color3.new(1, 1, 1)
				else Color3.fromRGB(176, 179, 183)
			value.Text = price
			value.TextColor3 = if tokens
				then Color3.fromRGB(89, 48, 13)
				else Color3.fromRGB(13, 67, 30)
			if not withIcon or markedCurrency ~= currency then
				if mark then
					mark:Destroy()
					mark, markedCurrency = nil, nil
				end
				if withIcon then
					local icon = Art.mark(
						button,
						if tokens then "token" else "robux",
						iconSize,
						if tokens then nil else Color3.fromRGB(13, 64, 27)
					)
					icon.AnchorPoint = Vector2.new(1, 0.5)
					icon.Position = UDim2.fromScale(0.315, 0.5)
					mark, markedCurrency = icon, currency
				end
			end
			value.Position = UDim2.fromScale(if withIcon then 0.36 else 0.035, 0.09)
			value.Size = UDim2.fromScale(if withIcon then 0.60 else 0.93, 0.82)
			value.TextXAlignment = if withIcon
				then Enum.TextXAlignment.Left
				else Enum.TextXAlignment.Center
		end
end

function Cards.orb(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	tint: Color3,
	icon: string,
	warm: boolean?
): Frame
	local root = Gui.frame(parent, "Orb", size, position)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.square(root)
	for step = 1, 7 do
		local spread = 1 + step * 0.085
		local glow = Art.shape(root, tint, 0.5, 0.5, spread, spread, 0, 0.5)
		glow.BackgroundTransparency = 0.89 + step * 0.014
	end
	local disc = Art.shape(root, tint, 0.5, 0.5, 1, 1, 0, 0.5)
	if not warm then
		Gui.stroke(disc, tint:Lerp(WHITE, 0.58), 2.8)
	end
	local light = if warm then Color3.fromRGB(255, 248, 160) else WHITE
	local hot = if warm then Color3.fromRGB(255, 175, 51) else tint:Lerp(WHITE, 0.17)
	for ring = 1, 12 do
		local fraction = 1 - ring * 0.068
		local color = tint:Lerp(hot, math.min(ring / 6, 1))
			:Lerp(light, math.clamp((ring - 3) / 13, 0, 1))
		Art.shape(disc, color, 0.5, 0.5, fraction, fraction, 0, 0.5).BackgroundTransparency = 0.15
	end
	local glyph = Art.mark(disc, icon, UDim2.fromScale(0.55, 0.55))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	return root
end

function Cards.tile(parent: Frame, item: Item, onBuy: () -> (), onDetails: (() -> ())?): Price
	local card = Gui.frame(parent, item.name, UDim2.fromScale(1, 1))
	card.LayoutOrder = #parent:GetChildren()
	Cards.round(card, 16)
	Cards.fill(card, item.color:Lerp(INK, 0.66), item.color:Lerp(INK, 0.89))
	Gui.stroke(card, item.color, 2)
	if item.badge then
		local badge =
			Gui.frame(card, "Badge", UDim2.fromScale(0.45, 0.075), UDim2.fromScale(0.275, 0.055))
		badge.BackgroundColor3, badge.BackgroundTransparency = item.color, 0
		Cards.round(badge, 12)
		Cards.label(
			badge,
			item.badge,
			UDim2.fromScale(0.92, 0.92),
			UDim2.fromScale(0.04, 0.04),
			12,
			true
		)
	end
	local orb = Cards.orb(
		card,
		UDim2.fromScale(0.54, 0.36),
		UDim2.fromScale(0.5, 0.335),
		item.color,
		item.icon
	)
	local flash = Motion.sparkle(orb)
	Scope.new(card).add(card.MouseEnter:Connect(flash))
	local title = Cards.label(
		card,
		item.name,
		UDim2.fromScale(0.94, 0.115),
		UDim2.fromScale(0.03, 0.515),
		23,
		true
	)
	Gui.textStroke(title, 2, card)
	Cards.label(
		card,
		item.description,
		UDim2.fromScale(0.88, if onDetails then 0.105 else 0.16),
		UDim2.fromScale(0.06, 0.63),
		14
	)
	if onDetails then
		Cards.oddsLink(card, UDim2.fromScale(0.72, 0.075), UDim2.fromScale(0.14, 0.742), onDetails)
	end
	local _, price =
		Cards.price(card, UDim2.fromScale(0.84, 0.165), UDim2.fromScale(0.08, 0.823), onBuy)
	return price
end

return Cards
