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
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 0.49), UDim2.fromScale(0, 0.51))
	Gui.padding(scroll, 8, 7)
	Gui.list(scroll, 9)
	local rows: { (Types.ClientState) -> () } = {}
	for index, def in rarity do
		local row =
			Gui.slab(scroll, def.id, UDim2.new(1, -9, 0, 58), UDim2.fromScale(0, 0), def.primary)
		row.LayoutOrder = index
		local name = Gui.left(
			Gui.text(
				row,
				def.name,
				UDim2.fromScale(0.65, 0.45),
				UDim2.fromScale(0.035, 0.06),
				20,
				true
			)
		)
		name.TextColor3 = Theme.readable(def.primary)
		local detail = Gui.left(
			Gui.text(row, "", UDim2.fromScale(0.68, 0.34), UDim2.fromScale(0.035, 0.55), 14)
		)
		detail.TextColor3 = Theme.muted
		local equipped = false
		local equip = Button.new(
			row,
			"EQUIP",
			UDim2.fromScale(0.235, 0.63),
			UDim2.fromScale(0.735, 0.15),
			def.secondary,
			function()
				Net.event("EquipTitle"):FireServer(if equipped then nil else def.id)
			end,
			15
		)
		equip.setEnabled(false)
		local lastOwned = -1
		table.insert(rows, function(state)
			local count = state.data.titles[def.id] or 0
			equipped = state.data.equippedTitle == def.id
			equip.setEnabled(count > 0)
			equip.label.Text = if equipped then "UNEQUIP" else "EQUIP"
			if lastOwned ~= count then
				lastOwned = count
				detail.Text = "1 / "
					.. BigNum.format(def.chance)
					.. "   •   "
					.. BigNum.format(count)
					.. " owned   •   ×"
					.. BigNum.format(def.essenceMult)
					.. " Essence"
			end
		end)
	end
	return function(state)
		for _, draw in rows do
			draw(state)
		end
	end
end

function TitlesView.new(parent: Frame, world: boolean): (Types.ClientState) -> ()
	local feature = Gui.slab(
		parent,
		"TitleRoll",
		UDim2.fromScale(0.982, if world then 0.98 else 0.47),
		UDim2.fromScale(0.009, 0),
		accent
	)
	local reel =
		Gui.frame(feature, "Reel", UDim2.fromScale(0.67, 0.55), UDim2.fromScale(0.285, 0.09))
	reel.BackgroundColor3 = Theme.ink
	reel.ClipsDescendants = true
	Gui.corner(reel, 14)
	local rim = Gui.stroke(reel, accent, 2, 0.36)
	local name = Gui.text(
		reel,
		"ROLL FOR A TITLE",
		UDim2.fromScale(0.96, 0.68),
		UDim2.fromScale(0.02, 0.01),
		if world then 49 else 33,
		true
	)
	local colors = Gui.gradient(name, Theme.text, Theme.muted, 17)
	local odds = Gui.text(
		reel,
		"",
		UDim2.fromScale(0.96, 0.29),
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
	local reduced = false
	local settle: thread? = nil
	local slide: Tween? = nil
	local lastCard: Types.TitleDef? = nil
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

		local result = if roll.pending then nil else roll.result
		local def = if result then Theme.titles[result.titleId] else roll.candidate
		if lastCard ~= def or lastResult ~= result or lastPending ~= roll.pending then
			lastCard, lastResult, lastPending = def, result, roll.pending
			if slide then
				slide:Cancel()
			end
			name.Text = if def
				then def.name
				elseif roll.pending then "ROLLING..."
				else "ROLL FOR A TITLE"
			rim.Color = if def then Theme.readable(def.primary) else accent
			colors.Color = if def
				then ColorSequence.new(Theme.readable(def.primary), Theme.readable(def.secondary))
				else ColorSequence.new(Theme.text, Theme.muted)
			odds.Text = if def and result
				then (if result.isNew then "NEW   •   " else "") .. "1 / " .. BigNum.format(
					def.chance
				)
				else ""
			if def and not reduced then
				name.Position = UDim2.fromScale(0.02, -0.22)
				slide = Theme.tween(
					name,
					if result then Theme.pop else Theme.quick,
					{ Position = UDim2.fromScale(0.02, 0.01) }
				)
			else
				name.Position = UDim2.fromScale(0.02, 0.01)
			end
		end
	end

	local lastEnd = 0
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
		if slide then
			slide:Cancel()
		end
	end)
	drawRoll(Session.get())

	return function(state)
		unlocked = state.data.zones.aura_shrine == true
		reduced = state.data.settings.reducedEffects
		luck.Text = "×" .. BigNum.format(state.stats.titleLuck) .. " LUCK"
		auto.set(state.data.settings.autoRoll, unlocked)
		if drawCollection then
			drawCollection(state)
		end
		scheduledDraw(Session.get())
	end
end

return TitlesView
