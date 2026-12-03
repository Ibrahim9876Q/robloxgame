--!strict
local Types = require(script.Parent.Parent.Types)

local list: { Types.CurrencyDef } = {
	{
		id = "essence",
		name = "Essence",
		color = Color3.fromRGB(235, 240, 255),
		icon = "E",
		order = 1,
	},
	{
		id = "shards",
		name = "Ascension Shards",
		color = Color3.fromRGB(110, 200, 255),
		icon = "S",
		order = 2,
	},
	{
		id = "runeDust",
		name = "Rune Dust",
		color = Color3.fromRGB(60, 240, 200),
		icon = "R",
		order = 3,
	},
	{ id = "energy", name = "Energy", color = Color3.fromRGB(255, 225, 60), icon = "N", order = 4 },
	{ id = "aether", name = "Aether", color = Color3.fromRGB(240, 90, 255), icon = "A", order = 5 },
}

return table.freeze(list)
