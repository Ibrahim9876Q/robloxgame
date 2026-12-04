--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local BoardCards = require(script.Parent.BoardCards)
local BoardPlates = require(script.Parent.BoardPlates)
local Gui = require(script.Parent.Components.Gui)
local Panel = require(script.Parent.Components.Panel)
local InfoText = require(script.Parent.InfoText)
local Milestone = require(script.Parent.Milestone)
local Theme = require(script.Parent.Theme)
local WayfindingBoard = require(script.Parent.WayfindingBoard)

local InfoBoard = {}
local travelAccents = {
	Theme.currencies.essence.color,
	Theme.zones.storm_spire.accent,
	Theme.currencies.aether.color,
}

local function line(parent: Instance, value: string, size: UDim2, position: UDim2, maxText: number)
	local label = BoardCards.line(parent, value, size, position, maxText, true, true)
	label.RichText = true
	return label
end

local function groups(entry: InfoText.Entry): { { string } }
	local result: { { string } } = {}
	local current: { string } = {}
	for index, value in entry.lines do
		if index == 1 or (entry.breaks and entry.breaks[index]) then
			current = {}
			table.insert(result, current)
		end
		table.insert(current, value)
	end
	return result
end

local function guide(parent: Frame, entry: InfoText.Entry, travel: boolean)
	local sections = groups(entry)
	local top = if entry.subtitle then 0.15 else 0.014
	local gap = 0.021
	local available = 0.987 - top - gap * (#sections - 1)
	if entry.subtitle then
		line(parent, entry.subtitle, UDim2.fromScale(0.94, 0.124), UDim2.fromScale(0.03, 0.007), 55)
	end
	local y = top
	for index, section in sections do
		local tint = if travel then travelAccents[index - 1] or entry.accent else entry.accent
		local height = available * #section / #entry.lines
		local card = BoardCards.frame(
			parent,
			"GuideSection",
			UDim2.fromScale(0.984, height),
			UDim2.fromScale(0.008, y),
			tint
		)
		local icon = if travel
			then if index == 1
				then "teleport"
				elseif index == #sections then "upgrades"
				else "sparkle"
			elseif entry.altar then "runes"
			elseif index == 1 then "info"
			else "sparkle"
		BoardCards.icon(card, icon, UDim2.fromScale(0.034, 0.5), UDim2.fromScale(0.108, 0.72), tint)
		local row = 0.91 / #section
		for rowIndex, value in section do
			line(
				card,
				value,
				UDim2.fromScale(0.82, row),
				UDim2.fromScale(0.151, 0.045 + (rowIndex - 1) * row),
				if entry.altar then 41 else 48
			)
		end
		y += height + gap
	end
end

local function catalog(parent: Frame, entry: InfoText.Entry, columns: number)
	if entry.subtitle then
		line(parent, entry.subtitle, UDim2.fromScale(0.94, 0.135), UDim2.fromScale(0.03, 0.006), 50)
	end
	local top = if entry.subtitle then 0.156 else 0.012
	local gap = 0.016
	local rows = math.ceil(#entry.lines / columns)
	local width = (0.984 - gap * (columns - 1)) / columns
	local height = (0.982 - top - gap * (rows - 1)) / rows
	for index, value in entry.lines do
		local cell = index - 1
		local card = BoardCards.frame(
			parent,
			"Rank",
			UDim2.fromScale(width, height),
			UDim2.fromScale(
				0.008 + cell % columns * (width + gap),
				top + math.floor(cell / columns) * (height + gap)
			),
			entry.accent
		)
		line(card, value, UDim2.fromScale(0.917, 0.9), UDim2.fromScale(0.055, 0.05), 43)
	end
end

function InfoBoard.new(surface: SurfaceGui, entry: InfoText.Entry): ((Types.ClientState) -> ())?
	local panel = Panel.new(
		surface,
		UDim2.fromScale(0.985, 0.982),
		UDim2.fromScale(0.0075, 0.009),
		string.upper(entry.title),
		entry.accent,
		nil,
		true
	)
	local display = Gui.frame(panel.body, "FieldGuide", UDim2.fromScale(1, 1))
	if entry.columns then
		catalog(display, entry, entry.columns)
	else
		guide(display, entry, entry.title == "Teleport & Lifts")
	end

	local altar = entry.altar
	local zone = if entry.zone then Theme.zones[entry.zone] else nil
	local requirement = if altar then altar.requirement elseif zone then zone.requirement else nil
	if not requirement or requirement.kind == "free" then
		return nil
	end
	local lock = BoardPlates.locked(panel.body, Milestone.label(requirement))
	return function(state)
		local open = if altar
			then Formulas.altarUnlocked(state.data, altar.id)
			else zone ~= nil and WayfindingBoard.isOpen(zone, state)
		display.Visible = open
		lock.Visible = not open
	end
end

return InfoBoard
