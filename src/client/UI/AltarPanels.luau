--!strict
-- Ref 14 + capture-10 at 1920x1080: stats stack projects to ~360x386 px near
-- the altar. Two ~360x180 px plates with a ~24 px gap. Fill RGB (12,10,14)
-- at 25% transparency; square corners (~1 px), a ~1 px black→pale gray rim.
-- Rates use 20–24 px lines, RPS and opened headings ~27 px, rule insets 7%.
-- Ref 15: matching ~360x386 px plate, ~39 px gold header/rule, inset ~19 px.
-- Four ~323x74 px milestone rows, ~9 px gaps, ~2 px corners. Their border
-- gradients run dark gray→olive green; text strokes project at ~1.5–2.5 px.
-- Number and reward gradients use light tint at 0%, saturated tint at 100%.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local RuneFormulas = require(Shared.RuneFormulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Milestone = require(script.Parent.Milestone)
local Theme = require(script.Parent.Theme)

type Draw = (Types.ClientState) -> ()
local AltarPanels = {}
local WHITE = Color3.fromRGB(248, 250, 246)
local DARK = Color3.fromRGB(12, 10, 14)
local GRAY = Color3.fromRGB(164, 170, 161)
local TEAL = Color3.fromRGB(15, 167, 181)
local LUCK = Color3.fromRGB(137, 224, 7)
local BULK = Color3.fromRGB(202, 64, 216)
local SPEED = Color3.fromRGB(214, 38, 68)
local BLUE = Color3.fromRGB(27, 163, 215)
local GOLD = Color3.fromRGB(214, 135, 21)
local YELLOW = Color3.fromRGB(235, 186, 74)
local GREEN = Color3.fromRGB(69, 203, 120)
local UNLOCK = Color3.fromRGB(5, 238, 108)
local ORANGE = Color3.fromRGB(248, 94, 11)
local RUNE_BULK: Types.StatId = "runeBulk"

local function plate(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	trim: Color3?,
	fill: Color3?
): Frame
	local box = Kit.panel(
		parent,
		{ size = size, position = position, border = trim or GRAY, fill = fill or DARK }
	)
	box.Name = name
	return box
end

local function line(
	parent: Instance,
	name: string,
	y: number,
	height: number,
	color: Color3,
	stroke: number?
): TextLabel
	return Kit.text(parent, name, {
		size = UDim2.fromScale(0.96, height),
		position = UDim2.fromScale(0.02, y),
		colors = { color:Lerp(WHITE, 0.46), color },
		stroke = stroke or 1.8,
		textSize = 82,
	})
end

local function rule(parent: Frame, y: number, color: Color3)
	Kit.divider(parent, {
		width = UDim.new(0.87, 0),
		position = UDim2.fromScale(0.5, y),
		color = color,
	})
end

local function write(label: TextLabel, value: string)
	if label.Text ~= value then
		label.Text = value
	end
end

local function duration(seconds: number): string
	local whole = math.floor(seconds)
	local hours, minutes = math.floor(whole / 3600), math.floor(whole / 60) % 60
	return if hours > 0
		then string.format("%dH %02dM %02dS", hours, minutes, whole % 60)
		else string.format("%dM %02dS", minutes, whole % 60)
end

local function statsView(root: Frame, altar: Types.RuneAltarDef): Draw
	local rates = plate(root, "Rates", UDim2.fromScale(1, 0.466), UDim2.fromScale(0, 0))
	local activity = plate(root, "Activity", UDim2.fromScale(1, 0.466), UDim2.fromScale(0, 0.534))
	local rate = line(rates, "", 0.048, 0.202, TEAL, 2.3)
	rule(rates, 0.264, Color3.fromRGB(47, 52, 49))
	local luck = line(rates, "", 0.29, 0.13, LUCK)
	local bulk = line(rates, "", 0.417, 0.13, BULK)
	local speed = line(rates, "", 0.544, 0.13, SPEED)
	local clone = line(rates, "", 0.671, 0.13, BLUE)
	local tick = line(rates, "", 0.798, 0.14, YELLOW)
	local openedLabel = line(activity, "", 0.054, 0.19, YELLOW, 2.3)
	rule(activity, 0.262, Color3.fromRGB(50, 47, 38))
	line(activity, "OPENED FOR:", 0.31, 0.115, WHITE, 1.5).FontFace = Kit.font("Bold")
	local time = line(activity, "", 0.435, 0.17, GREEN, 2.0)
	rule(activity, 0.64, Color3.fromRGB(48, 53, 48))
	local discovered = line(activity, "", 0.72, 0.20, BLUE, 2.3)
	local pool = Catalog.pools[altar.id]
	return function(state)
		local data = state.data
		local cloneBonus = Players.LocalPlayer:GetAttribute("RuneCloneBonus")
		local clones = if typeof(cloneBonus) == "number" then cloneBonus else 0
		local copies = 1 + clones
		local base = state.stats.multipliers
		if copies > 1 then
			base = table.clone(base)
			base[RUNE_BULK] /= copies
		end
		local stats = RuneFormulas.altarStats(data, altar.id, base)
		local progress = data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		local seconds = if progress then progress.seconds else 0
		local found = 0
		for _, def in pool do
			if (data.runes[def.id] or 0) > 0 then
				found += 1
			end
		end
		write(rate, BigNum.format(stats.rps * copies) .. " RPS")
		write(luck, "x" .. BigNum.format(stats.luck) .. " RUNE LUCK")
		write(bulk, "+" .. BigNum.format(stats.bulk) .. " RUNE BULK")
		write(speed, "x" .. BigNum.format(stats.speed) .. " RUNE SPEED")
		write(clone, "+" .. BigNum.format(clones) .. " RUNE CLONE")
		write(tick, BigNum.format(1 / stats.interval) .. "/s TICK SPEED")
		write(openedLabel, BigNum.format(opened) .. " OPENED")
		write(time, duration(seconds))
		write(discovered, string.format("%d/%d DISCOVERED", found, #pool))
	end
end

type MilestoneRow = {
	box: Frame,
	opens: TextLabel,
	reward: TextLabel,
	gradient: UIGradient,
	scope: TextLabel,
}

local function rewardText(
	def: Types.RuneMilestoneDef,
	runes: { [string]: number }
): (string, Color3, string)
	if def.kind == "unlockRune" then
		local rune = def.runeId and Catalog.byId[def.runeId]
		return "UNLOCKS "
			.. (if rune then Catalog.displayName(rune, runes[rune.id] or 0) else "???"),
			UNLOCK,
			"TO THIS RUNE ONLY"
	end
	local stat: Types.StatId? = def.stat
	local localOnly = stat ~= nil and RuneFormulas.isAltarStat(stat)
	local color = if stat == "runeLuck"
		then LUCK
		elseif stat == "runeSpeed" then BLUE
		elseif stat == "runeBulk" then BULK
		else YELLOW
	return string.upper(def.label),
		if def.kind == "add" then ORANGE else color,
		if localOnly then "TO THIS RUNE ONLY" else "PERMANENT BONUS"
end

local function milestonesView(root: Frame, altar: Types.RuneAltarDef): Draw
	local panel = plate(root, "Milestones", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	line(panel, "MILESTONES", 0.018, 0.077, GOLD, 2.3)
	local track = Gui.frame(
		panel,
		"MilestoneTrack",
		UDim2.fromScale(0.892, 0.015),
		UDim2.fromScale(0.054, 0.099)
	)
	Gui.panelFace(track, Color3.fromRGB(56, 95, 34), Color3.fromRGB(13, 30, 10))
	local fill = Gui.frame(track, "Fill", UDim2.fromScale(0, 1))
	fill.BackgroundColor3 = Color3.fromRGB(102, 177, 32)
	fill.BackgroundTransparency = 0
	Gui.gradient(fill, Color3.fromRGB(146, 212, 71), Color3.fromRGB(45, 104, 18))
	local rows: { MilestoneRow } = {}
	for index = 1, 4 do
		local cell = plate(
			panel,
			"Milestone",
			UDim2.fromScale(0.892, 0.197),
			UDim2.fromScale(0.054, 0.139 + (index - 1) * 0.216),
			Color3.fromRGB(52, 118, 24),
			Color3.fromRGB(19, 20, 18)
		)
		local opens = line(cell, "", 0.099, 0.168, WHITE, 1.2)
		opens.FontFace = Kit.font("Bold")
		local reward = line(cell, "", 0.294, 0.405, WHITE, 2.1)
		local gradient = reward:FindFirstChildOfClass("UIGradient")
			or Gui.gradient(reward, WHITE, WHITE)
		local note = line(cell, "", 0.736, 0.15, WHITE, 1.15)
		note.FontFace = Kit.font("Bold")
		rows[index] =
			{ box = cell, opens = opens, reward = reward, gradient = gradient, scope = note }
	end
	local complete = line(panel, "ALL MILESTONES REACHED", 0.39, 0.18, GREEN)
	local milestones = Catalog.milestones[altar.id]
	local lastOpened: number? = nil
	local lastDiscovered = false
	local unlockRuneId: string? = nil
	for _, milestone in milestones do
		if milestone.kind == "unlockRune" then
			unlockRuneId = milestone.runeId
			break
		end
	end
	return function(state)
		local progress = state.data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		local discovered = unlockRuneId ~= nil and (state.data.runes[unlockRuneId] or 0) > 0
		if opened == lastOpened and discovered == lastDiscovered then
			return
		end
		lastOpened, lastDiscovered = opened, discovered
		local index = 1
		local previous = 0
		for _, milestone in milestones do
			if milestone.opened <= opened then
				previous = milestone.opened
				continue
			end
			local row = rows[index]
			if index == 1 then
				local earned = BigNum.new(opened - previous)
				local goal = BigNum.new(milestone.opened - previous)
				fill.Size = UDim2.fromScale(Theme.fraction(earned, goal), 1)
			end
			local reward, color, note = rewardText(milestone, state.data.runes)
			row.box.Visible = true
			write(row.opens, BigNum.format(milestone.opened) .. " OPENS")
			if row.reward.Text ~= reward then
				row.gradient.Color = ColorSequence.new(color:Lerp(WHITE, 0.31), color)
				row.reward.Text = reward
			end
			write(row.scope, note)
			index += 1
			if index > #rows then
				break
			end
		end
		for hidden = index, #rows do
			rows[hidden].box.Visible = false
		end
		complete.Visible = index == 1
		if index == 1 then
			fill.Size = UDim2.fromScale(1, 1)
		end
	end
end

function AltarPanels.new(parent: Frame, altar: Types.RuneAltarDef, right: boolean): Draw
	local content =
		Gui.frame(parent, "AltarPanel", UDim2.fromScale(0.98, 0.98), UDim2.fromScale(0.01, 0.01))
	Gui.aspect(content, 12 / 9)
	local draw = if right then milestonesView(content, altar) else statsView(content, altar)
	if altar.requirement.kind == "free" then
		return draw
	end
	local locked =
		plate(parent, "LockedAltar", UDim2.fromScale(0.98, 0.466), UDim2.fromScale(0.01, 0.27))
	local title = line(locked, string.upper(altar.name), 0.075, 0.24, altar.color)
	title.Size = UDim2.fromScale(0.73, 0.24)
	title.Position = UDim2.fromScale(0.205, 0.075)
	Glyphs.draw(
		locked,
		"locked",
		UDim2.fromScale(0.15, 0.28),
		UDim2.fromScale(0.035, 0.055),
		YELLOW
	)
	rule(locked, 0.36, Color3.fromRGB(60, 62, 59))
	line(locked, string.upper(Milestone.label(altar.requirement)), 0.43, 0.20, WHITE)
	local progress = line(locked, "", 0.68, 0.18, altar.color)
	return function(state)
		local _, text, unlocked = Milestone.read(state.data, altar.requirement)
		content.Visible = unlocked
		locked.Visible = not unlocked
		if unlocked then
			draw(state)
		else
			write(progress, text)
		end
	end
end

return AltarPanels
