--!strict
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local Kit = require(script.Parent.Kit)
local Scope = require(script.Parent.Scope)

local Artwork = {}
local rgb = Color3.fromRGB
local scale = UDim2.fromScale
local offset = UDim2.fromOffset
local ink = rgb(8, 5, 12)
local white = rgb(255, 255, 255)

export type NodeView = {
	button: TextButton,
	render: (Color3, string, boolean, boolean) -> (),
}

function Artwork.backdrop(parent: PlayerGui, order: number): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "EssenceSkillTreeBackdrop"
	screen.DisplayOrder = order
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local fill = Gui.frame(screen, "DarkBackdrop", scale(1, 1))
	fill.BackgroundColor3 = white
	fill.BackgroundTransparency = 0
	fill.Active = true
	fill.ClipsDescendants = true
	local shade = Gui.gradient(fill, rgb(16, 16, 16), rgb(23, 0, 28), 156)
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(16, 16, 16)),
		ColorSequenceKeypoint.new(0.54, rgb(19, 11, 24)),
		ColorSequenceKeypoint.new(1, rgb(23, 0, 28)),
	})

	local width, height = 1920, 1080
	local pattern = Gui.frame(fill, "HexPattern", offset(width, height), scale(0.5, 0.5))
	pattern.AnchorPoint = Vector2.new(0.5, 0.5)
	local zoom = Gui.scale(pattern)
	local function resize()
		local size = fill.AbsoluteSize
		zoom.Scale = math.max(0.01, size.X / width, size.Y / height)
	end
	local scope = Scope.new(screen)
	scope.add(fill:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	-- Each cell paints just its upper three edges. Neighbors supply the rest.
	local radius = 72
	local step = radius * math.sqrt(3)
	local angles = { -60, 0, 60 }
	for column = -1, math.ceil(width / (radius * 1.5)) do
		local x = column * radius * 1.5
		for row = 0, math.ceil(height / step) + 1 do
			local y = step * (row + (column % 2) / 2)
			for index, angle in angles do
				local edge = Gui.frame(
					pattern,
					"HexEdge",
					offset(radius, 3),
					offset(
						x + (index - 2) * radius * 0.75,
						y - step * (if index == 2 then 0.5 else 0.25)
					)
				)
				edge.AnchorPoint = Vector2.new(0.5, 0.5)
				edge.BackgroundColor3 = rgb(78, 53, 103)
				edge.BackgroundTransparency = 0.86
				edge.Rotation = angle
			end
		end
	end
	screen.Parent = parent
	resize()
	return screen
end

local function hexLayer(parent: Instance, color: Color3, fraction: number, zIndex: number)
	-- Rotating three centered rectangles forms a flat-topped regular hexagon.
	for _, angle in { 0, 60, -60 } do
		local piece = Gui.frame(parent, "HexFace", scale(fraction * 0.5, fraction), scale(0.5, 0.5))
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.BackgroundColor3 = color
		piece.BackgroundTransparency = 0
		piece.Rotation = angle
		piece.ZIndex = zIndex
	end
end

function Artwork.node(
	parent: Instance,
	size: UDim2,
	id: string,
	name: string,
	fill: Color3
): NodeView
	local button = Instance.new("TextButton")
	button.Name = id
	button.Size = size
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.BackgroundColor3 = fill
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Text = ""
	button.ZIndex = 2
	button.Parent = parent
	Gui.corner(button, 9)
	Gui.aspect(button, size.X.Offset / size.Y.Offset)
	local rim = Gui.stroke(button, white, 2)
	local halo = Gui.frame(button, "OwnedGlow", scale(1.04, 1.06), scale(0.5, 0.5))
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.corner(halo, 11)
	local glow = Gui.stroke(halo, white, 6, 0.7)
	local sigil = Gui.frame(button, "Sigil", scale(0.20, 0.33), scale(0.50, 0.235))
	sigil.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.aspect(sigil, 2 / math.sqrt(3))
	hexLayer(sigil, white, 1, 2)
	hexLayer(sigil, ink, 0.70, 3)
	hexLayer(sigil, white, 0.35, 4)
	local title = Kit.text(button, name, {
		size = scale(0.88, 0.31),
		position = scale(0.06, 0.40),
		textSize = 20,
	})
	title.TextWrapped = true
	title.TextScaled = true
	local status = Kit.text(button, "", {
		size = scale(0.92, 0.22),
		position = scale(0.04, 0.73),
		textSize = 15,
	})
	status.FontFace = Kit.font("Bold")
	local facets: { Frame } = {}
	for _, facet in sigil:GetChildren() do
		if facet:IsA("Frame") and facet.ZIndex ~= 3 then
			table.insert(facets, facet)
		end
	end
	local lastColor: Color3? = nil
	local lastStatus: string? = nil
	local lastOwned, lastSelected = false, false
	return {
		button = button,
		render = function(color, message, owned, selected)
			if
				color == lastColor
				and message == lastStatus
				and owned == lastOwned
				and selected == lastSelected
			then
				return
			end
			lastColor, lastStatus, lastOwned, lastSelected = color, message, owned, selected
			button.BackgroundColor3 = fill:Lerp(color, if selected or owned then 0.24 else 0.10)
			rim.Color = if selected then color:Lerp(white, 0.54) else color
			rim.Transparency = if selected or owned then 0.04 else 0.44
			halo.Visible = owned
			glow.Color = color
			for _, facet in facets do
				facet.BackgroundColor3 = color
			end
			status.Text = message
			status.TextColor3 = color:Lerp(white, 0.27)
		end,
	}
end

function Artwork.exit(parent: Frame, close: () -> ())
	local hit = Instance.new("TextButton")
	hit.Name = "Exit"
	hit.Text = ""
	hit.Position = scale(0.005, 0.986)
	hit.AnchorPoint = Vector2.new(0, 1)
	hit.AutoButtonColor = false
	hit.BorderSizePixel = 0
	hit.BackgroundTransparency = 1
	hit.Active = true
	hit.Modal = true
	hit.ZIndex = 10
	hit.Parent = parent
	Gui.aspect(hit, 226 / 60)
	local scope = Scope.new(hit)
	local function resize()
		local size = parent.AbsoluteSize
		hit.Size = if size.Y < 600 and size.X > size.Y
			then scale(0.22, 0.12)
			elseif size.X < size.Y then scale(0.28, 0.064)
			else scale(226 / 1920, 60 / 1080)
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()

	local face = Gui.frame(hit, "Gloss", scale(1, 1))
	face.BackgroundColor3 = white
	face.BackgroundTransparency = 0
	Gui.corner(face, 3)
	Gui.stroke(face, rgb(41, 13, 28), 4).BorderStrokePosition = Enum.BorderStrokePosition.Inner
	local gloss = Gui.gradient(face, rgb(166, 71, 76), rgb(36, 9, 28), 13)
	gloss.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(170, 83, 87)),
		ColorSequenceKeypoint.new(0.46, rgb(98, 24, 46)),
		ColorSequenceKeypoint.new(1, rgb(37, 13, 35)),
	})
	Kit.text(face, "EXIT", {
		size = scale(0.91, 0.85),
		position = scale(0.075, 0.073),
		align = Enum.TextXAlignment.Left,
		stroke = 2,
		textSize = 25,
	})
	scope.add(hit.Activated:Connect(function()
		Button.playClick()
		close()
	end))
end

return Artwork
