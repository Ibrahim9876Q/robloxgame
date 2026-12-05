--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Gui = require(script.Parent.Components.Gui)
local Cards = require(script.Parent.ShopCards)

local Dialogs = {}
local RUNE_LUCK: Types.StatId = "runeLuck"

local function modal(parent: Frame, title: string, size: UDim2): (Frame, Frame)
	local overlay = Gui.frame(parent, "ShopDialog", UDim2.fromScale(1, 1))
	overlay.BackgroundColor3, overlay.BackgroundTransparency = Cards.ink, 0.22
	overlay.Active = true
	overlay.ZIndex = 9
	Cards.round(overlay, 24)
	local box = Gui.frame(overlay, title, size, UDim2.fromScale(0.5, 0.5))
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	Cards.round(box, 18)
	Cards.fill(box, Color3.fromRGB(53, 24, 100), Color3.fromRGB(17, 8, 40))
	Gui.stroke(box, Cards.purple, 2)
	Cards.label(
		box,
		title,
		UDim2.fromScale(0.74, 0.13),
		UDim2.fromScale(0.05, 0.05),
		29,
		true,
		true
	)
	local close = Cards.button(
		box,
		UDim2.fromScale(0.14, 0.13),
		UDim2.fromScale(0.82, 0.05),
		function()
			overlay:Destroy()
		end
	)
	Cards.fill(close, Color3.fromRGB(240, 84, 124), Color3.fromRGB(140, 27, 71))
	Cards.label(close, "Close", UDim2.fromScale(0.9, 1), UDim2.fromScale(0.05, 0), 15, true)
	return overlay, box
end

function Dialogs.confirmSkip(parent: Frame, price: number, confirm: () -> ())
	local overlay, box = modal(parent, "Skip Ascension?", UDim2.fromScale(0.76, 0.51))
	Cards.label(
		box,
		"Gain one Ascension and its permanent boost. This applies the normal Ascension reset to Essence and active Rebirths.",
		UDim2.fromScale(0.90, 0.46),
		UDim2.fromScale(0.05, 0.23),
		22,
		false,
		true
	)
	local _, draw = Cards.price(
		box,
		UDim2.fromScale(0.5, 0.21),
		UDim2.fromScale(0.25, 0.72),
		function()
			overlay:Destroy()
			confirm()
		end
	)
	draw("Tokens", Cards.amount(price), true)
end

local function percent(probability: number): string
	if probability == 0 then
		return "0%"
	end
	local value = probability * 100
	return (
		if value >= 0.001
			then string.format("%.7f", value):gsub("0+$", ""):gsub("%.$", "")
			else string.format("%.4e", value)
	) .. "%"
end

function Dialogs.odds(parent: Frame, state: Types.ClientState, multiplier: number, isSurge: boolean)
	local _, box = modal(parent, "Rune Odds", UDim2.fromScale(0.92, 0.89))
	local copy = table.clone(state.stats)
	copy.multipliers = table.clone(state.stats.multipliers)
	copy.multipliers[RUNE_LUCK] *= multiplier
	local note = if multiplier > 1
		then "Per roll: current odds / odds with this boost. Values are rounded."
		elseif
			isSurge
		then "A surge is active. A new surge extends its duration. Values are rounded."
		else "This perk is already active. Values are rounded."
	Cards.label(box, note, UDim2.fromScale(0.9, 0.08), UDim2.fromScale(0.05, 0.18), 15, false, true)

	local scroll = Gui.scroll(box, UDim2.fromScale(0.9, 0.68), UDim2.fromScale(0.05, 0.28))
	Gui.list(scroll, 3)
	for _, altar in Config.RuneAltars do
		local progress = state.data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		local before = Catalog.probabilities(
			altar.id,
			Formulas.altarStats(state.data, altar.id, state.stats).luck,
			opened
		)
		local after = Catalog.probabilities(
			altar.id,
			Formulas.altarStats(state.data, altar.id, copy).luck,
			opened
		)
		local heading = Cards.label(
			scroll,
			altar.name,
			UDim2.new(1, -6, 0, 25),
			UDim2.fromScale(0, 0),
			17,
			true,
			true
		)
		heading.LayoutOrder = #scroll:GetChildren()
		heading.TextColor3 = Cards.gold
		for index, rune in Catalog.pools[altar.id] do
			local unlocked = Formulas.runeUnlocked(altar.id, rune.id, opened)
			local name = Cards.label(
				scroll,
				rune.name
					.. "  |  "
					.. percent(if unlocked then before[index] else 0)
					.. "  /  "
					.. percent(if unlocked then after[index] else 0),
				UDim2.new(1, -6, 0, 21),
				UDim2.fromScale(0, 0),
				14,
				false,
				true
			)
			name.LayoutOrder = #scroll:GetChildren()
		end
	end
end

return Dialogs
