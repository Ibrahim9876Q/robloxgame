--!strict
-- Refs 04–05 at 1920×1080: ~289×244 cards, 16 px column/row gaps.
-- Olive stops: RGB (22, 15, 0), (40, 30, 3), (103, 77, 3) at 0/.46/1.
-- Rose stops: RGB (22, 11, 15), (33, 19, 23), (52, 34, 40) at 0/.46/1.
-- Card trim ~2 px with 3 px radius. Coin outer diameter ~111 px, rim
-- ~14 px, outline ~2.5 px. Gold ring RGB (255, 223, 39) → (245, 150, 0)
-- → (241, 57, 7). Pink ring RGB (255, 226, 148) → (252, 122, 150)
-- → (251, 20, 145). Card names ~25 px with 2.5 px dark stroke.
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)

local Cards = {}

local GOLD = { Color3.fromRGB(255, 235, 96), Color3.fromRGB(248, 154, 17) }
local GOLD_RING =
	{ Color3.fromRGB(255, 223, 39), Color3.fromRGB(245, 150, 0), Color3.fromRGB(241, 57, 7) }
local ROSE_RING =
	{ Color3.fromRGB(255, 226, 148), Color3.fromRGB(252, 122, 150), Color3.fromRGB(251, 20, 145) }
local OLIVE = { Color3.fromRGB(22, 15, 0), Color3.fromRGB(40, 30, 3), Color3.fromRGB(103, 77, 3) }
local ROSE = { Color3.fromRGB(22, 11, 15), Color3.fromRGB(33, 19, 23), Color3.fromRGB(52, 34, 40) }
local GOLD_BORDER = Color3.fromRGB(116, 104, 56)
local ROSE_BORDER = Color3.fromRGB(97, 57, 61)
Cards.gold = GOLD
Cards.goldRing = GOLD_RING
Cards.roseRing = ROSE_RING

function Cards.gradient(parent: Instance, top: Color3, middle: Color3, bottom: Color3)
	local tone = Instance.new("UIGradient")
	tone.Rotation = 90
	tone.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.46, middle),
		ColorSequenceKeypoint.new(1, bottom),
	})
	tone.Parent = parent
end

function Cards.coin(
	parent: Instance,
	x: number,
	y: number,
	height: number,
	mint: { Color3 },
	faint: boolean
)
	local ring = Gui.frame(parent, "TokenCoin", UDim2.fromScale(0.8, height), UDim2.fromScale(x, y))
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundColor3 = if faint then Color3.fromRGB(130, 118, 108) else Color3.new(1, 1, 1)
	Gui.square(ring)
	Gui.corner(ring, 999)
	Gui.stroke(ring, Color3.fromRGB(20, 7, 4), 2.6)
	Cards.gradient(ring, mint[1], mint[2], mint[3])
	local center =
		Gui.frame(ring, "Inset", UDim2.fromScale(0.73, 0.73), UDim2.fromScale(0.135, 0.135))
	center.BackgroundColor3 = Color3.fromRGB(21, 13, 10)
	Gui.corner(center, 999)
	Gui.stroke(center, Color3.fromRGB(38, 15, 8), 1.3)
	local star = Kit.text(center, "★", {
		size = UDim2.fromScale(0.8, 0.8),
		position = UDim2.fromScale(0.10, 0.085),
		colors = { mint[2], mint[3] },
		stroke = 2.2,
		textSize = 55,
	})
	star.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
	star.TextTransparency = if faint then 0.4 else 0
end

function Cards.art(parent: Instance, icon: string)
	local well =
		Gui.frame(parent, "Artwork", UDim2.fromScale(0.32, 0.49), UDim2.fromScale(0.34, 0.055))
	Gui.square(well)
	local glyph = Kit.icon(icon)
	if type(glyph) == "function" then
		glyph(well)
	else
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = glyph
		image.Parent = well
	end
end

function Cards.tile(parent: Frame, order: number, name: string, rose: boolean): Frame
	local stops = if rose then ROSE else OLIVE
	local card = Kit.panel(parent, {
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0, 0),
		fill = Color3.new(1, 1, 1),
		border = if rose then ROSE_BORDER else GOLD_BORDER,
	})
	card.LayoutOrder = order
	card.Name = name
	card.BackgroundTransparency = 0.06
	Cards.gradient(card, stops[1], stops[2], stops[3])
	Kit.text(card, name, {
		size = UDim2.fromScale(0.95, 0.14),
		position = UDim2.fromScale(0.025, 0.57),
		colors = GOLD,
		stroke = 2.5,
		textSize = 27,
	})
	return card
end

return Cards
