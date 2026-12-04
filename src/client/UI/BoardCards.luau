--!strict
local Gui = require(script.Parent.Components.Gui)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Theme = require(script.Parent.Theme)

local BoardCards = {}
local ink = Color3.fromRGB(9, 12, 22)

function BoardCards.frame(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	accent: Color3
): Frame
	local card = Gui.frame(parent, name, size, position)
	local _, rim = Gui.panelFace(card, accent, ink, true)
	rim.Color = ink:Lerp(accent, 0.42)
	local edge =
		Gui.frame(card, "Accent", UDim2.fromScale(0.008, 0.84), UDim2.fromScale(0.009, 0.08))
	edge.BackgroundColor3 = accent
	edge.BackgroundTransparency = 0
	return card
end

function BoardCards.icon(
	parent: Instance,
	icon: string,
	position: UDim2,
	size: UDim2,
	accent: Color3
)
	local badge = Gui.frame(parent, "Badge", size, position)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	Gui.square(badge)
	Gui.panelFace(badge, accent, ink, true)
	Glyphs.draw(
		badge,
		icon,
		UDim2.fromScale(0.79, 0.79),
		UDim2.fromScale(0.105, 0.105),
		Theme.readable(accent)
	)
end

function BoardCards.line(
	parent: Instance,
	value: string,
	size: UDim2,
	position: UDim2,
	maxText: number,
	bold: boolean?,
	wrap: boolean?
): TextLabel
	local label = Gui.left(Gui.text(parent, value, size, position, maxText, bold))
	label.TextWrapped = wrap == true
	label.TextScaled = true
	return label
end

return BoardCards
