--!strict
local Types = require(script.Parent.Parent.Types)

local list: { Types.ZoneDef } = {
	{
		id = "pale_hollow",
		name = "The Pale Hollow",
		order = 1,
		cost = 0,
		currency = "essence",
		ascensionsRequired = 0,
		accent = Color3.fromRGB(230, 235, 255),
	},
	{
		id = "rune_sanctum",
		name = "Rune Sanctum",
		order = 2,
		cost = 80000,
		currency = "essence",
		ascensionsRequired = 0,
		accent = Color3.fromRGB(60, 240, 200),
	},
	{
		id = "aura_shrine",
		name = "Aura Shrine",
		order = 3,
		cost = 100000000,
		currency = "essence",
		ascensionsRequired = 0,
		accent = Color3.fromRGB(255, 90, 210),
	},
	{
		id = "storm_spire",
		name = "Storm Spire",
		order = 4,
		cost = 3,
		currency = "shards",
		ascensionsRequired = 1,
		accent = Color3.fromRGB(255, 225, 60),
	},
	{
		id = "twilight_field",
		name = "Twilight Field",
		order = 5,
		cost = 400000000000000,
		currency = "essence",
		ascensionsRequired = 3,
		accent = Color3.fromRGB(255, 140, 80),
	},
	{
		id = "rift",
		name = "The Rift",
		order = 6,
		cost = 5E+22,
		currency = "essence",
		ascensionsRequired = 10,
		accent = Color3.fromRGB(240, 50, 255),
	},
	{
		id = "astral_field",
		name = "Astral Field",
		order = 7,
		cost = 1,
		currency = "aether",
		ascensionsRequired = 0,
		accent = Color3.fromRGB(90, 230, 255),
	},
}

return table.freeze(list)
