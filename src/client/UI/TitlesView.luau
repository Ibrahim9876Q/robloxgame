--!strict
-- No dedicated Titles menu reference. Applying refs 04 and 10 at 1080p:
-- dark RGB (12,10,14), 3 px corners, 1.5 px tinted rim, ~61 px list rows
-- with 9 px gaps, ~36 px glossy action buttons and 1.5–2.5 px text outlines.
-- Orange-gold accent RGB (226,115,48); label gradient adapts to title rarity.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local Net = require(Shared.Net)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local Glyphs = require(script.Parent.Kit.Glyphs)
local MenuView = require(script.Parent.MenuView)
local Scope = require(script.Parent.Scope)
local Session = require(script.Parent.RollSession)
local TitlesCollection = require(script.Parent.TitlesCollection)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local CooldownRing = require(script.Parent.Components.CooldownRing)
local Toggle = require(script.Parent.Components.Toggle)

local TitlesView = {}
local worldAccent = Theme.zones.aura_shrine.accent
local function menuAuto(parent: Frame, accentColor: Color3): Toggle.Toggle
	local row = Kit.panel(parent, {
		size = UDim2.fromScale(0.4, 0.25),
		position = UDim2.fromScale(0.55, 0.70),
		border = accentColor,
	})
	Kit.text(row, "Auto Roll", {
		size = UDim2.fromScale(0.58, 0.8),
		position = UDim2.fromScale(0.045, 0.10),
		textSize = 17,
		align = Enum.TextXAlignment.Left,
	})
	local on = false
	local toggle = Controls.action(
		row,
		"OFF",
		UDim2.fromScale(0.34, 0.76),
		UDim2.fromScale(0.63, 0.12),
		Kit.colors.advanced,
		function()
			Net.event("SetSetting"):FireServer("autoRoll", not on)
		end,
		15
	)
	return {
		root = row,
		set = function(value, enabled)
			on = value
			toggle.label.Text = if value then "ON" else "OFF"
			toggle.setEnabled(enabled ~= false)
			toggle.setColor(if value then Kit.colors.prime else Kit.colors.advanced)
		end,
	}
end

function TitlesView.new(parent: Frame, world: boolean): (Types.ClientState) -> ()
	local accent = if world then worldAccent else Kit.colors.titles
	local feature = if world
		then Gui.slab(
			parent,
			"TitleRoll",
			UDim2.fromScale(0.982, 0.98),
			UDim2.fromScale(0.009, 0),
			accent
		)
		else Kit.panel(parent, {
			size = UDim2.fromScale(0.982, 0.43),
			position = UDim2.fromScale(0.009, 0),
			border = accent,
		})
	local function text(
		textParent: Instance,
		value: string,
		size: UDim2,
		position: UDim2,
		pixels: number,
		display: boolean?
	): TextLabel
		if world then
			return Gui.text(textParent, value, size, position, pixels, display)
		end
		local label =
			Kit.text(textParent, value, { size = size, position = position, textSize = pixels })
		label.FontFace = Kit.font(if display then "Heavy" else "Bold")
		return label
	end
	local reel =
		Gui.frame(feature, "LastResult", UDim2.fromScale(0.67, 0.55), UDim2.fromScale(0.285, 0.09))
	reel.BackgroundColor3 = Theme.ink
	Gui.corner(reel, if world then 14 else 3)
	local rim = Gui.stroke(reel, accent, 2, 0.36)
	local name = text(
		reel,
		"ROLL FOR A TITLE",
		UDim2.fromScale(0.96, 0.65),
		UDim2.fromScale(0.02, 0.01),
		if world then 49 else 33,
		true
	)
	local colors = Gui.gradient(name, Theme.text, Theme.muted, 17)
	local odds = text(
		reel,
		"",
		UDim2.fromScale(0.96, 0.30),
		UDim2.fromScale(0.02, 0.66),
		if world then 24 else 15
	)
	odds.TextColor3 = Theme.muted
	local drawRing =
		CooldownRing.new(feature, UDim2.fromScale(0.19, 0.56), UDim2.fromScale(0.041, 0.09), accent)
	if world then
		Icons.new(
			feature,
			"titles",
			UDim2.fromScale(0.105, 0.30),
			UDim2.fromScale(0.085, 0.215),
			Theme.readable(accent)
		)
	else
		Glyphs.draw(
			feature,
			"titles",
			UDim2.fromScale(0.105, 0.3),
			UDim2.fromScale(0.085, 0.215),
			Theme.readable(accent)
		)
	end
	local button: { label: TextLabel, setEnabled: (boolean) -> () } = if world
		then Button.new(
			feature,
			"ROLL",
			UDim2.fromScale(0.19, 0.23),
			UDim2.fromScale(0.041, 0.69),
			accent,
			Session.request,
			34
		)
		else Controls.action(
			feature,
			"ROLL",
			UDim2.fromScale(0.19, 0.23),
			UDim2.fromScale(0.041, 0.69),
			accent,
			Session.request,
			21
		)
	local luck = Gui.left(
		text(
			feature,
			"",
			UDim2.fromScale(0.24, 0.21),
			UDim2.fromScale(0.285, 0.73),
			if world then 23 else 16,
			true
		)
	)
	luck.TextColor3 = Theme.readable(accent)
	local auto = if world
		then Toggle.new(
			feature,
			"Auto Roll",
			UDim2.fromScale(0.40, 0.25),
			UDim2.fromScale(0.55, 0.70),
			function(value)
				Net.event("SetSetting"):FireServer("autoRoll", value)
			end
		)
		else menuAuto(feature, accent)

	local drawCollection = if world then nil else TitlesCollection(parent)
	local scope = Scope.new(parent)
	local unlocked = false
	local settle: thread? = nil
	local lastEnd = 0
	local lastResult: Session.Result? = nil
	local lastPending = false

	local function drawRoll(roll: Session.Roll)
		local readyAt = roll.endsAt - os.clock()
		button.setEnabled(unlocked and not roll.pending and readyAt <= 0)
		button.label.Text = if not unlocked
			then "LOCKED"
			elseif roll.pending then "ROLLING"
			elseif readyAt > 0 then "WAIT"
			else "ROLL"
		drawRing(roll.startedAt, roll.endsAt)

		local result = roll.result
		if lastResult == result and lastPending == roll.pending then
			return
		end
		lastResult, lastPending = result, roll.pending
		local def = if result then Theme.titles[result.titleId] else nil
		name.Text = if def
			then def.name
			elseif roll.pending then "ROLLING..."
			else "ROLL FOR A TITLE"
		rim.Color = if def then Theme.readable(def.primary) else accent
		colors.Color = if def
			then ColorSequence.new(Theme.readable(def.primary), Theme.readable(def.secondary))
			else ColorSequence.new(Theme.text, Theme.muted)
		odds.Text = if def and result
			then (if result.isNew then "NEW   •   " else "") .. "1 in " .. BigNum.format(
				def.chance
			)
			else ""
	end

	local function scheduledDraw(roll: Session.Roll)
		drawRoll(roll)
		if lastEnd == roll.endsAt then
			return
		end
		lastEnd = roll.endsAt
		if settle then
			task.cancel(settle)
		end
		settle = task.delay(math.max(0, roll.endsAt - os.clock()), function()
			settle = nil
			drawRoll(Session.get())
		end)
	end

	if not world then
		scope.add(Session.changed:Connect(function()
			scheduledDraw(Session.get())
		end))
		scope.onDestroy(function()
			if settle then
				task.cancel(settle)
			end
		end)
	end
	drawRoll(Session.get())

	return function(state)
		unlocked = state.data.zones.aura_shrine == true
		luck.Text = "×" .. BigNum.format(state.stats.titleLuck) .. " LUCK"
		auto.set(state.data.settings.autoRoll, unlocked)
		if drawCollection then
			drawCollection(state)
		end
		if world then
			drawRoll(Session.get())
		else
			scheduledDraw(Session.get())
		end
	end
end

local menu = MenuView.new("Titles", "titles", Kit.colors.titles, function(parent)
	return TitlesView.new(parent, false)
end)
TitlesView.open = menu.open
TitlesView.close = menu.close

return TitlesView
