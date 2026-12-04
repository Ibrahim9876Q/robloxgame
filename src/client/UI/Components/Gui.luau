--!strict
local Theme = require(script.Parent.Parent.Theme)
local Workspace = game:GetService("Workspace")

local Gui = {}
local screenStrokes: { [UIStroke]: number } = {}
setmetatable(screenStrokes, { __mode = "k" })
local viewportScale = 1
local viewportChanged: RBXScriptConnection? = nil

local function pixelThickness(thickness: number): number
	return math.max(if thickness >= 3.5 then 2 else 1, math.round(thickness * viewportScale))
end

local function resizeStrokes()
	local camera = Workspace.CurrentCamera
	viewportScale = if camera then math.clamp(camera.ViewportSize.Y / 1080, 0.42, 1.25) else 1
	for stroke, thickness in pairs(screenStrokes) do
		stroke.Thickness = pixelThickness(thickness)
	end
end

local function watchCamera()
	if viewportChanged then
		viewportChanged:Disconnect()
	end
	local camera = Workspace.CurrentCamera
	viewportChanged = if camera
		then camera:GetPropertyChangedSignal("ViewportSize"):Connect(resizeStrokes)
		else nil
	resizeStrokes()
end

local cameraChanged = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()
script.Destroying:Once(function()
	cameraChanged:Disconnect()
	if viewportChanged then
		viewportChanged:Disconnect()
	end
end)

local function isWorld(parent: Instance): boolean
	return parent:IsA("SurfaceGui")
		or parent:IsA("BillboardGui")
		or parent:FindFirstAncestorWhichIsA("SurfaceGui") ~= nil
		or parent:FindFirstAncestorWhichIsA("BillboardGui") ~= nil
end

local function sizeStroke(stroke: UIStroke, parent: Instance, thickness: number)
	if isWorld(parent) then
		stroke.Thickness = thickness
	else
		screenStrokes[stroke] = thickness
		stroke.Thickness = pixelThickness(thickness)
	end
end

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
	local corner = object:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.clamp(radius, 0, 4))
	corner.Parent = object
	return corner
end

function Gui.stroke(object: GuiObject, color: Color3, thickness: number, fade: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	sizeStroke(stroke, object, thickness)
	stroke.Transparency = fade or 0
	stroke.Parent = object
	return stroke
end

function Gui.textStroke(label: TextLabel, thickness: number, parent: Instance): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.ink
	if parent:IsA("SurfaceGui") or parent:FindFirstAncestorWhichIsA("SurfaceGui") then
		stroke.Thickness = math.clamp(thickness * 0.45, 0.75, 1.35)
		stroke.Transparency = 0.22
	else
		stroke.Transparency = 0.08
		sizeStroke(stroke, parent, math.clamp(thickness, 2, 3))
	end
	stroke.Parent = label
	return stroke
end

function Gui.gradient(
	object: GuiObject | UIStroke,
	top: Color3,
	bottom: Color3,
	rotation: number?
): UIGradient
	local gradient = object:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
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
	label.TextWrapped = true
	label.TextScaled = true
	Gui.textStroke(label, if display then 2.7 else 2, parent)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = 1
	local world = isWorld(parent)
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
	layout.CellSize = UDim2.new(1 / columns, -gap * (columns - 1) / columns, 0, height)
	layout.CellPadding = UDim2.fromOffset(gap, gap)
	layout.FillDirectionMaxCells = columns
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return layout
end

function Gui.panelFace(
	object: GuiObject,
	accent: Color3,
	fill: Color3?,
	bold: boolean?
): (UIGradient, UIStroke)
	object.BackgroundColor3 = Color3.new(1, 1, 1)
	object.BackgroundTransparency = 0
	Gui.corner(object, 2)
	local base = fill or Theme.surface
	local gradient = Gui.gradient(
		object,
		base:Lerp(accent, if bold then 0.38 else 0.21),
		base:Lerp(Theme.ink, 0.52)
	)
	local border = Gui.stroke(
		object,
		Theme.ink:Lerp(accent, if bold then 0.43 else 0.28),
		if bold then 4 else 3.5
	)
	border.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	return gradient, border
end

function Gui.slab(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	accent: Color3
): (Frame, Frame, UIGradient, UIStroke)
	local outer = Gui.frame(parent, name, size, position)
	local plate = Gui.frame(outer, "Plate", UDim2.fromScale(1, 1))
	local gradient, stroke = Gui.panelFace(plate, accent)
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
	local outer, _, gradient, stroke = Gui.slab(parent, name, size, position, accent)
	gradient.Rotation = 27
	local function paint(color: Color3)
		local tint = Theme.vivid(color)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, tint:Lerp(Theme.raised, if bold then 0.52 else 0.70)),
			ColorSequenceKeypoint.new(0.56, tint:Lerp(Theme.surface, 0.82)),
			ColorSequenceKeypoint.new(1, Theme.ink),
		})
		stroke.Color = Theme.ink:Lerp(tint, if bold then 0.52 else 0.35)
	end
	paint(accent)
	return outer, paint
end

return Gui
