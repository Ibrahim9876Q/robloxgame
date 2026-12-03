--!strict
local Gui = require(script.Parent.Components.Gui)
local Theme = require(script.Parent.Theme)
local InfoText = require(script.Parent.InfoText)

local InfoBoard = {}

function InfoBoard.new(surface: SurfaceGui, entry: InfoText.Entry)
	local frame = Gui.tintedSlab(
		surface,
		"FieldGuide",
		UDim2.fromScale(0.984, 0.977),
		UDim2.fromScale(0.008, 0.01),
		entry.accent,
		true
	)
	local title = Gui.left(
		Gui.text(
			frame,
			entry.title,
			UDim2.fromScale(0.92, 0.16),
			UDim2.fromScale(0.04, 0.035),
			91,
			true
		)
	)
	title.TextColor3 = Theme.readable(entry.accent)
	local rule =
		Gui.frame(frame, "Rule", UDim2.fromScale(0.92, 0.0075), UDim2.fromScale(0.04, 0.20))
	rule.BackgroundColor3 = entry.accent
	Gui.gradient(rule, entry.accent, Theme.raised, 0)
	local contentTop = 0.231
	if entry.subtitle then
		Gui.left(
			Gui.text(
				frame,
				entry.subtitle,
				UDim2.fromScale(0.92, 0.085),
				UDim2.fromScale(0.04, contentTop),
				42
			)
		)
		contentTop += 0.095
	end
	local columns = entry.columns or 1
	local rows = math.ceil(#entry.lines / columns)
	local height = (0.971 - contentTop) / rows
	for index, line in entry.lines do
		local cell = index - 1
		local row = math.floor(cell / columns)
		local column = cell % columns
		local width = 0.92 / columns
		local text = Gui.left(
			Gui.text(
				frame,
				line,
				UDim2.fromScale(width - 0.012, height * 0.92),
				UDim2.fromScale(0.04 + column * width, contentTop + row * height),
				51
			)
		)
		text.RichText = true
	end
end

return InfoBoard
