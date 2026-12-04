--!strict
-- Phase 10 refs 17–18 and Phase 9 capture-13, scaled to 1920x1080:
-- The foreshortened wall uses roughly the left 625x820 px. Its top edge falls
-- about 20° in capture-13 and rises about 55° in ref 18 as the player moves.
-- Center title ~130x56 px near the upper rail; body glyphs ~22–34 px on
-- the near side, with ~13–22 px between paragraph groups. Use Montserrat
-- Heavy Italic, white (255,255,255), and black (11,8,10) 1.5–3 px strokes.
-- Rune title gradient stops 0/0.5/1: (225,249,255)/(146,218,255)/(49,151,243).
-- Dark face (12,10,14), ~32% transparent, with two cyan (80,224,245) edge
-- inlays ~1–2 px wide. Square wall corners. Existing anchors supply perspective.
local Kit = require(script.Parent.Kit)
local InfoText = require(script.Parent.InfoText)
local Gui = require(script.Parent.Components.Gui)
local Style = require(script.Parent.Kit.Style)
local Glyphs = require(script.Parent.Kit.Glyphs)

local InfoBoard = {}

local function inlay(parent: Frame, x: number, color: Color3)
	local rail = Instance.new("Frame")
	rail.Name = "Inlay"
	rail.BorderSizePixel = 0
	rail.Position = UDim2.fromScale(x, 0.015)
	rail.Size = UDim2.fromScale(0.006, 0.97)
	rail.BackgroundColor3 = color
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.19, 0.84),
		NumberSequenceKeypoint.new(0.50, 1),
		NumberSequenceKeypoint.new(0.81, 0.84),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	fade.Parent = rail
	rail.Parent = parent
end

function InfoBoard.new(surface: SurfaceGui, entry: InfoText.Entry)
	surface.Brightness = 1
	local isRune = entry.title == "Runes"
	local accent = if isRune then Color3.fromRGB(49, 151, 243) else entry.accent
	local frame = Instance.new("Frame")
	frame.Name = "FieldGuide"
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.Parent = surface
	Gui.panelFace(frame, accent, Style.fill, true)

	local railColor = if isRune then Color3.fromRGB(80, 224, 245) else accent
	inlay(frame, 0.015, railColor)
	inlay(frame, 0.979, railColor)
	local header =
		Gui.frame(frame, "GuideRibbon", UDim2.fromScale(0.94, 0.17), UDim2.fromScale(0.03, 0.02))
	Style.ribbon(header, accent)
	Gui.stroke(header, Style.black, 4).BorderStrokePosition = Enum.BorderStrokePosition.Inner
	Glyphs.draw(header, "sparkle", UDim2.fromScale(0.068, 0.55), UDim2.fromScale(0.91, 0.225))
	Kit.text(header, string.upper(entry.title), {
		size = UDim2.fromScale(0.87, 0.9),
		position = UDim2.fromScale(0.04, 0.05),
		colors = if isRune
			then { Color3.fromRGB(225, 249, 255), Color3.fromRGB(146, 218, 255), accent }
			else {
				accent:Lerp(Color3.new(1, 1, 1), 0.82),
				accent:Lerp(Color3.new(1, 1, 1), 0.38),
				accent,
			},
		stroke = 4,
		textSize = 85,
	})

	local top = 0.235
	if entry.subtitle then
		local subtitle = Kit.text(frame, entry.subtitle, {
			size = UDim2.fromScale(0.90, 0.085),
			position = UDim2.fromScale(0.05, top),
			stroke = 2.5,
			textSize = 36,
			align = Enum.TextXAlignment.Left,
		})
		subtitle.RichText = true
		top += 0.105
	end
	local columns = entry.columns or 1
	local rows = math.ceil(#entry.lines / columns)
	local gap = 0.019
	local rowHeight = (0.965 - top - (entry.breakCount or 0) * gap) / rows
	local width = 0.908 / columns
	local sectionOffset = 0
	for index, line in entry.lines do
		if entry.breaks and entry.breaks[index] then
			sectionOffset += gap
		end
		local cell = index - 1
		local label = Kit.text(frame, line, {
			size = UDim2.fromScale(width - 0.012, rowHeight * 0.94),
			position = UDim2.fromScale(
				0.046 + cell % columns * width,
				top + math.floor(cell / columns) * rowHeight + sectionOffset
			),
			stroke = 2.5,
			textSize = if columns == 1 then 37 else 29,
			align = Enum.TextXAlignment.Left,
		})
		label.RichText = true
		label.TextWrapped = true
	end
end

return InfoBoard
