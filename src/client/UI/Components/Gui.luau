--!strict
local Theme = require(script.Parent.Parent.Theme)

local Gui = {}

function Gui.screen(parent: PlayerGui, name: string, order: number): (ScreenGui, Frame)
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.DisplayOrder = order
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local layer = Gui.frame(screen, "Canvas", UDim2.fromScale(1, 1))
	screen.Parent = parent
	return screen, layer
end

function Gui.frame(parent: Instance, name: string, size: UDim2, position: UDim2?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = size
	frame.Position = position or UDim2.fromScale(0, 0)
	frame.Parent = parent
	return frame
end

function Gui.corner(object: GuiObject, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
	return corner
end

function Gui.stroke(object: GuiObject, color: Color3, thickness: number, fade: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = fade or 0
	stroke.Parent = object
	return stroke
end

function Gui.gradient(
	object: GuiObject | UIStroke,
	top: Color3,
	bottom: Color3,
	rotation: number?
): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = rotation or 90
	gradient.Parent = object
	return gradient
end

function Gui.text(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	maxSize: number,
	display: boolean?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.FontFace = if display then Theme.display else Theme.body
	label.Text = text
	label.TextColor3 = Theme.text
	label.TextScaled = true
	label.TextWrapped = true
	if display then
		label.TextStrokeColor3 = Theme.ink
		label.TextStrokeTransparency = 0.32
	end
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = 1
	local world = parent:IsA("SurfaceGui") or parent:FindFirstAncestorWhichIsA("SurfaceGui") ~= nil
	constraint.MaxTextSize = if world then math.round(maxSize * 1.25) else maxSize
	constraint.Parent = label
	label.Parent = parent
	return label
end

function Gui.left(label: TextLabel): TextLabel
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

function Gui.scale(parent: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = parent
	return scale
end

function Gui.square(parent: GuiObject)
	Gui.aspect(parent, 1)
end

function Gui.aspect(parent: GuiObject, ratio: number): UIAspectRatioConstraint
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = ratio
	aspect.AspectType = Enum.AspectType.FitWithinMaxSize
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = parent
	return aspect
end

function Gui.padding(parent: GuiObject, x: number, y: number): UIPadding
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, x)
	padding.PaddingRight = UDim.new(0, x)
	padding.PaddingTop = UDim.new(0, y)
	padding.PaddingBottom = UDim.new(0, y)
	padding.Parent = parent
	return padding
end

function Gui.list(parent: GuiObject, gap: number, horizontal: boolean?): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

function Gui.scroll(parent: Instance, size: UDim2, position: UDim2): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = size
	scroll.Position = position
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = Theme.muted
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	scroll.Parent = parent
	return scroll
end

function Gui.grid(parent: GuiObject, columns: number, height: number, gap: number): UIGridLayout
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(1 / columns, -gap, 0, height)
	layout.CellPadding = UDim2.fromOffset(gap, gap)
	layout.FillDirectionMaxCells = columns
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return layout
end

function Gui.slab(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	accent: Color3
): (Frame, Frame, UIGradient, UIStroke)
	local outer = Gui.frame(parent, name, size, position)
	local penumbra = Gui.frame(outer, "Penumbra", UDim2.new(1, 6, 1, 6), UDim2.fromOffset(-3, 2))
	penumbra.BackgroundColor3 = Theme.ink
	penumbra.BackgroundTransparency = 0.72
	Gui.corner(penumbra, 19)
	local shadow = Gui.frame(outer, "Shadow", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 4))
	shadow.BackgroundColor3 = Theme.ink
	shadow.BackgroundTransparency = 0.41
	Gui.corner(shadow, 17)
	local plate = Gui.frame(outer, "Plate", UDim2.fromScale(1, 1))
	plate.BackgroundColor3 = Color3.new(1, 1, 1)
	plate.BackgroundTransparency = 0.12
	Gui.corner(plate, 17)
	local gradient = Gui.gradient(plate, Theme.raised:Lerp(accent, 0.19), Theme.ink, 31)
	Gui.stroke(plate, accent, 5, 0.88)
	local stroke = Gui.stroke(plate, accent, 1.5, 0.40)
	return outer, plate, gradient, stroke
end

function Gui.tintedSlab(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	accent: Color3,
	bold: boolean
): (Frame, (Color3) -> ())
	local outer, plate, gradient, stroke = Gui.slab(parent, name, size, position, accent)
	local glow = Gui.stroke(plate, accent, if bold then 6 else 5, 0.74)
	plate.BackgroundTransparency = if bold then 0.08 else 0.13
	stroke.Thickness = if bold then 2 else 1.5
	stroke.Transparency = 0.24
	gradient.Rotation = 27
	local function paint(color: Color3)
		local tint = Theme.vivid(color)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tint:Lerp(Theme.raised, if bold then 0.62 else 0.73)),
			ColorSequenceKeypoint.new(0.44, tint:Lerp(Theme.surface, 0.88)),
			ColorSequenceKeypoint.new(1, Theme.ink),
		})
		stroke.Color = tint:Lerp(Theme.text, 0.35)
		glow.Color = tint
	end
	paint(accent)
	return outer, paint
end

return Gui
