--!strict
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)

local Art = {}
local WHITE = Color3.fromRGB(255, 250, 240)

function Art.shape(
	parent: Instance,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	angle: number?,
	radius: number?
): Frame
	local item = Gui.frame(parent, "Shape", UDim2.fromScale(w, h), UDim2.fromScale(x, y))
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.BackgroundColor3 = color
	item.BackgroundTransparency = 0
	item.Rotation = angle or 0
	if radius then
		Gui.corner(item, 0).CornerRadius = UDim.new(radius, 0)
	end
	return item
end

type Piece = { number }
local marks: { [string]: { Piece } } = {
	essence = { { 0.5, 0.5, 0.6, 0.6, 45 } },
	runes = {
		{ 0.34, 0.34, 0.38, 0.38, 0, 0.5 },
		{ 0.66, 0.34, 0.38, 0.38, 0, 0.5 },
		{ 0.34, 0.66, 0.38, 0.38, 0, 0.5 },
		{ 0.66, 0.66, 0.38, 0.38, 0, 0.5 },
	},
	sparkle = {
		{ 0.5, 0.5, 0.41, 0.41, 45 },
		{ 0.5, 0.5, 0.90, 0.10, 0, 0.5 },
		{ 0.5, 0.5, 0.10, 0.90, 0, 0.5 },
	},
	upgrades = {
		{ 0.33, 0.39, 0.29, 0.13, 45 },
		{ 0.33, 0.59, 0.29, 0.13, -45 },
		{ 0.64, 0.39, 0.29, 0.13, 45 },
		{ 0.64, 0.59, 0.29, 0.13, -45 },
	},
	close = { { 0.5, 0.5, 0.80, 0.07, 45, 0.5 }, { 0.5, 0.5, 0.80, 0.07, -45, 0.5 } },
	cart = {
		{ 0.15, 0.16, 0.21, 0.055, 0, 0.5 },
		{ 0.28, 0.39, 0.055, 0.51, -15, 0.5 },
		{ 0.80, 0.40, 0.055, 0.39, 16, 0.5 },
		{ 0.56, 0.23, 0.59, 0.052, 0, 0.5 },
		{ 0.55, 0.58, 0.48, 0.056, 0, 0.5 },
		{ 0.41, 0.76, 0.13, 0.13, 0, 0.5 },
		{ 0.70, 0.76, 0.13, 0.13, 0, 0.5 },
	},
	titles = {
		{ 0.50, 0.64, 0.73, 0.25, 0, 0.08 },
		{ 0.23, 0.49, 0.22, 0.40, -18, 0.06 },
		{ 0.77, 0.49, 0.22, 0.40, 18, 0.06 },
		{ 0.50, 0.41, 0.33, 0.33, 45 },
		{ 0.50, 0.82, 0.74, 0.09, 0, 0.12 },
	},
	magnet = {
		{ 0.20, 0.41, 0.17, 0.46, 0, 0.10 },
		{ 0.80, 0.41, 0.17, 0.46, 0, 0.10 },
		{ 0.30, 0.64, 0.17, 0.33, -45, 0.34 },
		{ 0.70, 0.64, 0.17, 0.33, 45, 0.34 },
		{ 0.5, 0.74, 0.34, 0.16, 0, 0.23 },
	},
}

local function draw(parent: Instance, name: string, fill: Color3)
	for _, piece in marks[name] do
		Art.shape(parent, fill, piece[1], piece[2], piece[3], piece[4], piece[5], piece[6])
	end
end

local function bolt(parent: Instance, fill: Color3)
	-- Horizontal slices follow the solid outline, including the two sharp shoulders.
	local spans = {
		{
			top = 0.04,
			bottom = 0.40,
			left = 0.72,
			right = 0.72,
			endLeft = 0.34,
			endRight = 0.55,
			rows = 13,
		},
		{
			top = 0.40,
			bottom = 0.56,
			left = 0.34,
			right = 0.84,
			endLeft = 0.17,
			endRight = 0.68,
			rows = 6,
		},
		{
			top = 0.56,
			bottom = 0.96,
			left = 0.46,
			right = 0.68,
			endLeft = 0.28,
			endRight = 0.28,
			rows = 14,
		},
	}
	for _, span in spans do
		local height = (span.bottom - span.top) / span.rows
		for row = 1, span.rows do
			local t = (row - 0.5) / span.rows
			local left = span.left + (span.endLeft - span.left) * t
			local right = span.right + (span.endRight - span.right) * t
			Art.shape(
				parent,
				fill,
				(left + right) / 2,
				span.top + (row - 0.5) * height,
				right - left,
				height + 0.004
			)
		end
	end
end

function Art.icon(parent: Instance, name: string, color: Color3?)
	local fill = color or WHITE
	if name == "energy" then
		bolt(parent, fill)
	elseif name == "robux" then
		local image = Instance.new("ImageLabel")
		image.Name = "Robux"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = "rbxasset://textures/ui/common/robux@3x.png"
		image.ImageColor3 = fill
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = parent
	elseif name == "token" then
		local coin = Art.shape(parent, Color3.new(1, 1, 1), 0.5, 0.5, 0.94, 0.94, 0, 0.5)
		Gui.gradient(coin, Color3.fromRGB(255, 239, 143), Color3.fromRGB(249, 149, 47))
		Gui.stroke(coin, Color3.fromRGB(132, 72, 15), 1.4)
		local face = Art.shape(coin, Color3.fromRGB(255, 211, 84), 0.5, 0.5, 0.75, 0.75, 0, 0.5)
		Gui.stroke(face, Color3.fromRGB(224, 127, 30), 1)
		local stamp =
			Gui.frame(face, "Star", UDim2.fromScale(0.68, 0.68), UDim2.fromScale(0.16, 0.16))
		draw(stamp, "sparkle", Color3.fromRGB(155, 88, 21))
	elseif marks[name] then
		draw(parent, name, fill)
	else
		local glyph = Kit.icon(name)
		if type(glyph) == "function" then
			glyph(parent)
		end
	end
end

function Art.mark(parent: Instance, name: string, size: UDim2, color: Color3?): Frame
	local mark = Gui.frame(parent, name, size)
	Gui.square(mark)
	Art.icon(mark, name, color)
	return mark
end

return Art
