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
	-- phase 8 space currencies
	{
		id = "stardust",
		name = "Stardust",
		color = Color3.fromRGB(255, 236, 140),
		icon = "*",
		order = 6,
	},
	{
		id = "moonstone",
		name = "Moonstone",
		color = Color3.fromRGB(196, 214, 255),
		icon = "M",
		order = 7,
	},
	{
		id = "nebulaGas",
		name = "Nebula Gas",
		color = Color3.fromRGB(255, 110, 220),
		icon = "G",
		order = 8,
	},
	{
		id = "cometShards",
		name = "Comet Shards",
		color = Color3.fromRGB(110, 235, 255),
		icon = "C",
		order = 9,
	},
	{
		id = "solarFlux",
		name = "Solar Flux",
		color = Color3.fromRGB(255, 160, 40),
		icon = "F",
		order = 10,
	},
	{
		id = "voidMatter",
		name = "Void Matter",
		color = Color3.fromRGB(150, 70, 255),
		icon = "V",
		order = 11,
	},
	{
		id = "starlight",
		name = "Starlight",
		color = Color3.fromRGB(235, 250, 255),
		icon = "L",
		order = 12,
	},
	{
		id = "quasarCores",
		name = "Quasar Cores",
		color = Color3.fromRGB(255, 80, 120),
		icon = "Q",
		order = 13,
	},
}

return table.freeze(list)
