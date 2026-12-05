--!strict
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Milestone = require(script.Parent.Milestone)
local Theme = require(script.Parent.Theme)

local BoardPlates = {}
local amber = Color3.fromRGB(255, 196, 108)

function BoardPlates.locked(parent: Frame, requirement: string): (Frame, TextLabel)
	local plate = Gui.frame(parent, "LockedPlate", UDim2.fromScale(1, 1))
	local fill =
		Gui.frame(plate, "LockCard", UDim2.fromScale(0.94, 0.86), UDim2.fromScale(0.03, 0.07))
	Gui.panelFace(fill, amber, Theme.ink, true)
	Glyphs.draw(fill, "locked", UDim2.fromScale(0.15, 0.27), UDim2.fromScale(0.425, 0.09), amber)
	local title =
		Gui.text(fill, "LOCKED", UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.05, 0.39), 86, true)
	title.TextColor3 = Theme.readable(amber)
	local hint = Gui.text(
		fill,
		requirement,
		UDim2.fromScale(0.94, 0.22),
		UDim2.fromScale(0.03, 0.69),
		56,
		true
	)
	hint.Name = "Requirement"
	return plate, hint
end

function BoardPlates.activity(
	billboard: BillboardGui,
	zone: Types.ZoneDef,
	title: string
): (Types.ClientState) -> ()
	local accent = Theme.readable(zone.accent)
	local plate = Gui.frame(
		billboard,
		"ActivityPlate",
		UDim2.fromScale(0.96, 0.92),
		UDim2.fromScale(0.02, 0.04)
	)
	local gradient, rim = Gui.panelFace(plate, accent, Theme.ink)
	gradient.Color = ColorSequence.new(Theme.surface:Lerp(accent, 0.26), Theme.surface)
	rim.Color = accent:Lerp(Theme.ink, 0.47)
	rim.Thickness = 1.5

	local function line(
		name: string,
		value: string,
		width: number,
		x: number,
		y: number,
		height: number,
		display: boolean
	)
		local label = Gui.left(
			Gui.text(
				plate,
				value,
				UDim2.fromScale(width, height),
				UDim2.fromScale(x, y),
				if display then 42 else 27,
				display
			)
		)
		label.Name = name
		label.TextWrapped = false
		label.TextScaled = true
		local outline = label:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Thickness = 1
		end
		return label
	end

	line("Activity", title, 0.9, 0.05, 0.09, 0.37, true).TextColor3 = accent
	line("Requirement", Milestone.label(zone.requirement), 0.51, 0.05, 0.51, 0.23, false)
	local amount = line("ProgressValue", "", 0.40, 0.55, 0.51, 0.23, false)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	local track = Gui.frame(plate, "Track", UDim2.fromScale(0.9, 0.10), UDim2.fromScale(0.05, 0.79))
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = Theme.ink
	Gui.corner(track, 3)
	local fill = Gui.frame(track, "Fill", UDim2.fromScale(0, 1))
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = accent
	Gui.corner(fill, 3)
	return function(state)
		local fraction, progress = Milestone.read(state.data, zone.requirement)
		amount.Text = progress
		fill.Visible = fraction > 0
		fill.Size = UDim2.fromScale(fraction, 1)
	end
end

return BoardPlates
