--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Scope = require(script.Parent.Scope)
local Session = require(script.Parent.RollSession)
local CollectionIndex = require(script.Parent.CollectionIndex)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local CooldownRing = require(script.Parent.Components.CooldownRing)
local Toggle = require(script.Parent.Components.Toggle)

local TitlesView = {}
local accent = Theme.zones.aura_shrine.accent
local rarity = table.clone(Config.Titles)
table.sort(rarity, function(a, b)
	return a.chance > b.chance
end)

local function collection(parent: Instance): (Types.ClientState) -> ()
	local indexBonus = Gui.left(
		Gui.text(parent, "", UDim2.fromScale(0.94, 0.068), UDim2.fromScale(0.031, 0.46), 19, true)
	)
	indexBonus.TextColor3 = Theme.readable(accent)
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 0.465), UDim2.fromScale(0, 0.535))
	Gui.padding(scroll, 8, 7)
	Gui.list(scroll, 9)
	local rows: { (Types.ClientState) -> () } = {}
	for index, def in rarity do
		local row, _, wash, border =
			Gui.slab(scroll, def.id, UDim2.new(1, -9, 0, 61), UDim2.fromScale(0, 0), Theme.line)
		row.LayoutOrder = index
		local name = Gui.left(
			Gui.text(row, "", UDim2.fromScale(0.65, 0.45), UDim2.fromScale(0.035, 0.06), 20, true)
		)
		local detail = Gui.left(
			Gui.text(row, "", UDim2.fromScale(0.68, 0.34), UDim2.fromScale(0.035, 0.55), 14)
		)
		detail.TextColor3 = Theme.muted
		local lock =
			Gui.frame(row, "Locked", UDim2.fromScale(0.235, 0.64), UDim2.fromScale(0.735, 0.18))
		Icons.new(
			lock,
			"locked",
			UDim2.fromScale(0.27, 0.80),
			UDim2.fromScale(0.02, 0.10),
			Theme.muted
		)
		Gui.text(lock, "LOCKED", UDim2.fromScale(0.70, 0.80), UDim2.fromScale(0.30, 0.10), 13, true).TextColor3 =
			Theme.muted

		local equipped = false
		local owned = false
		local equip = Button.new(
			row,
			"EQUIP",
			UDim2.fromScale(0.235, 0.63),
			UDim2.fromScale(0.735, 0.15),
			Theme.readable(def.secondary),
			function()
				if owned then
					Net.event("EquipTitle"):FireServer(if equipped then nil else def.id)
				end
			end,
			15
		)
		equip.root.Visible = false
		equip.setEnabled(false)
		local lastOwned = -1
		local odds = "1 in " .. BigNum.format(def.chance)
		table.insert(rows, function(state)
			local count = state.data.titles[def.id] or 0
			owned = count > 0
			equipped = owned and state.data.equippedTitle == def.id
			equip.root.Visible = owned
			equip.setEnabled(owned)
			lock.Visible = not owned
			equip.label.Text = if equipped then "UNEQUIP" else "EQUIP"
			if lastOwned ~= count then
				lastOwned = count
				local tint = if owned then def.primary else Theme.line
				name.Text = if owned or def.chance < 1000 then def.name else "???"
				name.TextColor3 = if owned then Theme.readable(def.primary) else Theme.muted
				border.Color = tint
				wash.Color = ColorSequence.new(
					Theme.raised:Lerp(tint, if owned then 0.31 else 0.14),
					Theme.ink
				)
				detail.Text = if owned
					then odds .. "  •  " .. BigNum.format(count) .. " owned  •  ×" .. BigNum.format(
						def.essenceMult
					) .. " Essence"
					else odds
			end
		end)
	end

	return function(state)
		indexBonus.Text = "Title Index: " .. CollectionIndex.detail(state, "titles")
		for _, draw in rows do
			draw(state)
		end
	end
end

function TitlesView.new(parent: Frame, world: boolean): (Types.ClientState) -> ()
	local feature = Gui.slab(
		parent,
		"TitleRoll",
		UDim2.fromScale(0.982, if world then 0.98 else 0.43),
		UDim2.fromScale(0.009, 0),
		accent
	)
	local reel =
		Gui.frame(feature, "LastResult", UDim2.fromScale(0.67, 0.55), UDim2.fromScale(0.285, 0.09))
	reel.BackgroundColor3 = Theme.ink
	Gui.corner(reel, 14)
	local rim = Gui.stroke(reel, accent, 2, 0.36)
	local name = Gui.text(
		reel,
		"ROLL FOR A TITLE",
		UDim2.fromScale(0.96, 0.65),
		UDim2.fromScale(0.02, 0.01),
		if world then 49 else 33,
		true
	)
	local colors = Gui.gradient(name, Theme.text, Theme.muted, 17)
	local odds = Gui.text(
		reel,
		"",
		UDim2.fromScale(0.96, 0.30),
		UDim2.fromScale(0.02, 0.66),
		if world then 24 else 15
	)
	odds.TextColor3 = Theme.muted
	local drawRing =
		CooldownRing.new(feature, UDim2.fromScale(0.19, 0.56), UDim2.fromScale(0.041, 0.09), accent)
	Icons.new(
		feature,
		"titles",
		UDim2.fromScale(0.105, 0.30),
		UDim2.fromScale(0.085, 0.215),
		Theme.readable(accent)
	)
	local button = Button.new(
		feature,
		"ROLL",
		UDim2.fromScale(0.19, 0.23),
		UDim2.fromScale(0.041, 0.69),
		accent,
		Session.request,
		if world then 34 else 21
	)
	local luck = Gui.left(
		Gui.text(
			feature,
			"",
			UDim2.fromScale(0.24, 0.21),
			UDim2.fromScale(0.285, 0.73),
			if world then 23 else 16,
			true
		)
	)
	luck.TextColor3 = Theme.readable(accent)
	local auto = Toggle.new(
		feature,
		"Auto Roll",
		UDim2.fromScale(0.40, 0.25),
		UDim2.fromScale(0.55, 0.70),
		function(value)
			Net.event("SetSetting"):FireServer("autoRoll", value)
		end
	)

	local drawCollection = if world then nil else collection(parent)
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

	scope.add(Session.changed:Connect(function()
		scheduledDraw(Session.get())
	end))
	scope.onDestroy(function()
		if settle then
			task.cancel(settle)
		end
	end)
	drawRoll(Session.get())

	return function(state)
		unlocked = state.data.zones.aura_shrine == true
		luck.Text = "×" .. BigNum.format(state.stats.titleLuck) .. " LUCK"
		auto.set(state.data.settings.autoRoll, unlocked)
		if drawCollection then
			drawCollection(state)
		end
		scheduledDraw(Session.get())
	end
end

return TitlesView
