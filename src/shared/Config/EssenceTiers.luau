--!strict
-- Essence colour tiers, unlocked by Ascension count. Index = tier number.
local Types = require(script.Parent.Parent.Types)

local list: { Types.EssenceTierDef } = {
	{
		index = 1,
		name = "Pale",
		color = Color3.fromRGB(255, 255, 255),
		accent = Color3.fromRGB(190, 210, 255),
		valueMult = 1,
		ascensionsRequired = 0,
	},
	{
		index = 2,
		name = "Verdant",
		color = Color3.fromRGB(70, 255, 120),
		accent = Color3.fromRGB(190, 255, 110),
		valueMult = 4,
		ascensionsRequired = 1,
	},
	{
		index = 3,
		name = "Azure",
		color = Color3.fromRGB(60, 150, 255),
		accent = Color3.fromRGB(130, 225, 255),
		valueMult = 20,
		ascensionsRequired = 3,
	},
	{
		index = 4,
		name = "Amethyst",
		color = Color3.fromRGB(170, 80, 255),
		accent = Color3.fromRGB(235, 150, 255),
		valueMult = 150,
		ascensionsRequired = 6,
	},
	{
		index = 5,
		name = "Crimson",
		color = Color3.fromRGB(255, 45, 70),
		accent = Color3.fromRGB(255, 150, 90),
		valueMult = 1.5e3,
		ascensionsRequired = 10,
	},
	{
		index = 6,
		name = "Aurum",
		color = Color3.fromRGB(255, 195, 35),
		accent = Color3.fromRGB(255, 245, 160),
		valueMult = 2.5e4,
		ascensionsRequired = 15,
	},
	{
		index = 7,
		name = "Celestial",
		color = Color3.fromRGB(255, 105, 200),
		accent = Color3.fromRGB(255, 210, 245),
		valueMult = 6e5,
		ascensionsRequired = 25,
	},
	{
		index = 8,
		name = "Void",
		color = Color3.fromRGB(35, 240, 255),
		accent = Color3.fromRGB(25, 15, 60),
		valueMult = 2e7,
		ascensionsRequired = 40,
	},
	{
		index = 9,
		name = "Prismatic",
		color = Color3.fromRGB(255, 255, 255),
		accent = Color3.fromRGB(255, 80, 255),
		valueMult = 1e9,
		ascensionsRequired = 60,
	},
}

return table.freeze(list)
