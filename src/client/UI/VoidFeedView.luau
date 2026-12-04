--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Players = game:GetService("Players")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Theme = require(script.Parent.Theme)
local WorldContext = require(script.Parent.WorldContext)
local Icons = require(script.Parent.Icons)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)

local VoidFeedView = {}
local accent = Theme.currencies.voidMatter.color
local fractions = { 0.1, 0.5, 1 }

function VoidFeedView.new(parent: Frame): (Types.ClientState) -> ()
	local selection: Types.CurrencyId = Config.Space.VOID_FEEDABLE[1] :: Types.CurrencyId
	local currencies: { [Types.CurrencyId]: Button.Button } = {}
	local render: (Types.ClientState) -> ()
	local header = Gui.frame(
		parent,
		"SelectedCurrency",
		UDim2.fromScale(0.98, 0.135),
		UDim2.fromScale(0.01, 0)
	)
	Gui.panelFace(header, accent, Theme.ink)
	local balance = Gui.left(
		Gui.text(
			header,
			"Choose a currency",
			UDim2.fromScale(0.85, 0.82),
			UDim2.fromScale(0.025, 0.09),
			24,
			true
		)
	)
	Icons.new(
		header,
		"voidMatter",
		UDim2.fromScale(0.09, 0.82),
		UDim2.fromScale(0.89, 0.09),
		accent
	)
	for index, id in Config.Space.VOID_FEEDABLE do
		local currency: Types.CurrencyId = id :: Types.CurrencyId
		local def = Theme.currencies[currency]
		local row = math.floor((index - 1) / 4)
		local col = (index - 1) % 4
		local columns = math.min(4, #Config.Space.VOID_FEEDABLE - row * 4)
		local width = 0.98 / columns
		local action = Button.new(
			parent,
			def.name,
			UDim2.fromScale(width - 0.01, 0.167),
			UDim2.fromScale(0.01 + col * width, 0.152 + row * 0.184),
			Theme.line,
			function()
				selection = currency
				local state = StateController.get()
				if state then
					render(state)
				end
			end,
			20
		)
		Icons.new(
			action.face,
			currency,
			UDim2.fromScale(0.21, 0.73),
			UDim2.fromScale(0.035, 0.135),
			def.color
		)
		action.label.Position = UDim2.fromScale(0.26, 0.06)
		action.label.Size = UDim2.fromScale(0.70, 0.88)
		currencies[currency] = action
	end
	local instruction = Gui.text(
		parent,
		"Stand on the feed ring and choose a share to convert.",
		UDim2.fromScale(0.98, 0.11),
		UDim2.fromScale(0.01, 0.53),
		23
	)
	instruction.TextColor3 = Theme.muted
	local actions: { Button.Button } = {}
	local previews: { TextLabel } = {}
	local hasGain: { boolean } = {}
	for index, fraction in fractions do
		local x = 0.01 + (index - 1) * 0.333
		local action = Button.new(
			parent,
			string.format("FEED %d%%", fraction * 100),
			UDim2.fromScale(0.31, 0.205),
			UDim2.fromScale(x, 0.745),
			accent,
			function()
				Net.event("FeedVoid"):FireServer(selection, fraction)
			end,
			23
		)
		action.setEnabled(false)
		actions[index] = action
		local preview =
			Gui.text(parent, "", UDim2.fromScale(0.31, 0.085), UDim2.fromScale(x, 0.65), 18, true)
		preview.TextColor3 = Theme.readable(accent)
		previews[index] = preview
	end

	local function refreshActions()
		local position = WorldContext.position(Players.LocalPlayer)
		local pad = WorldContext.part("Pads", "VoidFeed")
		local nearby = position ~= nil
			and pad ~= nil
			and (position - pad.Position).Magnitude <= Config.Space.VOID_FEED_RANGE
		instruction.Text = if nearby
			then "Choose how much to convert into Void Matter."
			else "Stand near the feed ring to convert a currency."
		for index, action in actions do
			action.setEnabled(nearby and hasGain[index] == true)
		end
	end
	local lastState: Types.ClientState? = nil
	local lastCurrency: Types.CurrencyId? = nil
	render = function(state)
		if lastState == state and lastCurrency == selection then
			refreshActions()
			return
		end
		lastState, lastCurrency = state, selection
		local amount = state.data.currencies[selection]
		local previousLogTotal = state.data.counters[Formulas.voidFeedCounter(selection)]
		for currency, action in currencies do
			action.setAccent(
				if currency == selection
					then Theme.currencyColor(currency, state.stats.essenceTier)
					else Theme.line
			)
		end
		balance.Text = Theme.currencies[selection].name
			.. "  ·  "
			.. BigNum.format(amount)
			.. " available"
		for index, fraction in fractions do
			local offered = if fraction == 1 then amount else BigNum.mulNum(amount, fraction)
			local gain = Formulas.voidGain(offered, state.stats.space.voidMult, previousLogTotal)
			local display = BigNum.format(gain)
			if gain.m > 0 and display == "0" then
				display = BigNum.format(gain.m) .. "e" .. tostring(gain.e)
			end
			previews[index].Text = "+" .. display .. " Void Matter"
			hasGain[index] = gain.m > 0
		end
		refreshActions()
	end
	return render
end

return VoidFeedView
