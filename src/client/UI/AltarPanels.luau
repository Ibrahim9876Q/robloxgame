--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Catalog = require(script.Parent.RuneCatalog)
local RequirementView = require(script.Parent.RequirementView)
local Theme = require(script.Parent.Theme)

type Draw = (Types.ClientState) -> ()
local AltarPanels = {}

local function row(parent: Frame, name: string, y: number, accent: Color3): TextLabel
	local label = Gui.left(
		Gui.text(parent, name, UDim2.fromScale(0.9, 0.095), UDim2.fromScale(0.05, y), 49, true)
	)
	label.TextColor3 = Theme.readable(accent)
	return label
end

local function write(label: TextLabel, text: string)
	if label.Text ~= text then
		label.Text = text
	end
end

local function duration(seconds: number): string
	local whole = math.floor(seconds)
	local hours, minutes = math.floor(whole / 3600), math.floor(whole / 60) % 60
	return if hours > 0
		then string.format("%dh %02dm %02ds", hours, minutes, whole % 60)
		else string.format("%dm %02ds", minutes, whole % 60)
end

local function statsView(panel: Frame, altar: Types.RuneAltarDef): Draw
	local rate = row(panel, "", 0.17, altar.color)
	local luck = row(panel, "", 0.29, Theme.success)
	local bulk = row(panel, "", 0.39, Theme.rare)
	local speed = row(panel, "", 0.49, altar.color)
	local openedLabel = row(panel, "", 0.64, Theme.gold)
	local time = row(panel, "", 0.74, Theme.text)
	local discovered = row(panel, "", 0.85, altar.color)
	local pool = Catalog.pools[altar.id]
	return function(state)
		local data = state.data
		local stats = Formulas.altarStats(data, altar.id, state.stats)
		local progress = data.runeAltars[altar.id]
		local opened, seconds = 0, 0
		if progress then
			opened, seconds = progress.opened, progress.seconds
		end
		local found = 0
		for _, def in pool do
			if (data.runes[def.id] or 0) > 0 then
				found += 1
			end
		end
		write(rate, BigNum.format(stats.rps) .. " RPS")
		write(luck, "x" .. BigNum.format(stats.luck) .. " Rune Luck")
		write(bulk, BigNum.format(stats.bulk) .. " Rune Bulk")
		write(speed, "x" .. BigNum.format(stats.speed) .. " Rune Speed")
		write(openedLabel, BigNum.format(opened) .. " opened")
		write(time, duration(seconds) .. " opening here")
		write(discovered, string.format("%d/%d discovered", found, #pool))
	end
end

local function milestonesView(panel: Frame, altar: Types.RuneAltarDef): Draw
	local rows: { Frame } = {}
	local rewards: { TextLabel } = {}
	local counts: { TextLabel } = {}
	for index = 1, 4 do
		local cell = Gui.frame(
			panel,
			"Milestone",
			UDim2.fromScale(0.92, 0.175),
			UDim2.fromScale(0.04, 0.18 + (index - 1) * 0.195)
		)
		cell.BackgroundColor3 = Theme.raised:Lerp(altar.secondary, 0.22)
		Gui.corner(cell, 12)
		Gui.stroke(cell, altar.color, 1.8, 0.52)
		rows[index] = cell
		rewards[index] = row(cell, "", 0.1, altar.color)
		rewards[index].Size = UDim2.fromScale(0.9, 0.49)
		counts[index] = row(cell, "", 0.60, Theme.text)
		counts[index].Size = UDim2.fromScale(0.9, 0.30)
	end
	local complete = row(panel, "All milestones reached", 0.43, Theme.success)
	local milestones = Catalog.milestones[altar.id]
	local last: number? = nil
	return function(state)
		local progress = state.data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		if opened == last then
			return
		end
		last = opened
		local index = 1
		for _, milestone in milestones do
			if milestone.opened <= opened then
				continue
			end
			if index > 4 then
				break
			end
			rows[index].Visible = true
			write(rewards[index], milestone.label)
			write(counts[index], BigNum.format(milestone.opened) .. " opens")
			index += 1
		end
		for hidden = index, 4 do
			rows[hidden].Visible = false
		end
		complete.Visible = index == 1
	end
end

function AltarPanels.new(parent: SurfaceGui, altar: Types.RuneAltarDef, right: boolean): Draw
	local plate = Gui.tintedSlab(
		parent,
		"AltarPanel",
		UDim2.fromScale(0.98, 0.97),
		UDim2.fromScale(0.01, 0.01),
		altar.color,
		true
	)
	local header =
		row(plate, if right then "MILESTONES" else string.upper(altar.name), 0.05, altar.color)
	local content = Gui.frame(plate, "Unlocked", UDim2.fromScale(1, 1))
	local locked =
		Gui.frame(plate, "Locked", UDim2.fromScale(0.92, 0.58), UDim2.fromScale(0.04, 0.21))
	local requirement = if not right
		then RequirementView.new(locked, altar.requirement, altar.color, true)
		else nil
	local draw = if right then milestonesView(content, altar) else statsView(content, altar)
	return function(state)
		local open = if requirement
			then requirement(state)
			else Formulas.altarUnlocked(state.data, altar.id)
		plate.Visible = open or not right
		header.Visible = open
		content.Visible = open
		locked.Visible = not open
		if open then
			draw(state)
		end
	end
end

return AltarPanels
