--!strict
-- Refs 14–15 + capture-10 at 1920x1080: name | odds columns read as one line,
-- centered over the altar. The list projects to ~155x181 px with 12–16 px
-- row spacing. No plate or corners; each row has ~1.5 px black outline and
-- a 0% lightened rarity hue→100% rarity hue gradient. Footer uses the altar
-- accent, separated from the odds by one half-row of space.

local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local Formulas = require(Shared.Formulas)
local Catalog = require(script.Parent.RuneCatalog)
local Kit = require(script.Parent.Kit)

local Chances = {}
local WHITE = Color3.fromRGB(247, 254, 250)

function Chances.new(parent: BillboardGui, altar: Types.RuneAltarDef): (Types.ClientState) -> ()
	local pool = Catalog.pools[altar.id]
	local lineHeight = 1 / (#pool + 1.45)
	local labels: { TextLabel } = {}
	for index, rune in pool do
		local tier = Catalog.tiers[Catalog.tier(rune)]
		local color = Kit.colors[string.lower(tier.name)] or rune.color
		labels[index] = Kit.text(parent, "", {
			size = UDim2.fromScale(1, lineHeight),
			position = UDim2.fromScale(0, (index - 1) * lineHeight),
			colors = { color:Lerp(WHITE, 0.30), color },
			stroke = 1.5,
			textSize = 46,
		})
	end
	Kit.text(parent, string.upper(altar.name), {
		size = UDim2.fromScale(1, lineHeight * 1.16),
		position = UDim2.fromScale(0, (#pool + 0.27) * lineHeight),
		colors = { altar.color:Lerp(WHITE, 0.42), altar.color },
		stroke = 1.8,
		textSize = 53,
	})

	local lastLuck, lastOpened = -1, -1
	local probabilities: { number } = {}
	return function(state)
		local stats = Formulas.altarStats(state.data, altar.id, state.stats)
		local progress = state.data.runeAltars[altar.id]
		local opened = if progress then progress.opened else 0
		if stats.luck ~= lastLuck or opened ~= lastOpened then
			lastLuck, lastOpened = stats.luck, opened
			probabilities = Catalog.probabilities(altar.id, stats.luck, opened)
		end
		for index, rune in pool do
			local value = Catalog.displayName(rune, state.data.runes[rune.id] or 0)
				.. " | "
				.. Catalog.chance(probabilities[index])
			local label = labels[index]
			if label.Text ~= value then
				label.Text = value
			end
		end
	end
end

return Chances
