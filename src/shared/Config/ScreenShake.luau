--!strict
export type Preset = { trauma: number, duration: number, fov: number?, flash: Color3? }
type Rarity = {
	name: string,
	minOdds: number,
	trauma: number,
	duration: number,
	fov: number?,
	flash: Color3?,
}

local rgb = Color3.fromRGB

local rarity: { Rarity } = {
	{ name = "Common", minOdds = 1, trauma = 0.14, duration = 0.19 },
	{ name = "Uncommon", minOdds = 25, trauma = 0.23, duration = 0.25 },
	{ name = "Rare", minOdds = 175, trauma = 0.37, duration = 0.37 },
	{ name = "Epic", minOdds = 1000, trauma = 0.52, duration = 0.45, flash = rgb(161, 103, 255) },
	{
		name = "Mythic",
		minOdds = 8000,
		trauma = 0.64,
		duration = 0.53,
		fov = 2.5,
		flash = rgb(255, 99, 198),
	},
	{
		name = "Legendary",
		minOdds = 25000,
		trauma = 0.74,
		duration = 0.64,
		fov = 4,
		flash = rgb(255, 189, 80),
	},
	{
		name = "Astral",
		minOdds = 75000,
		trauma = 0.84,
		duration = 0.76,
		fov = -5.5,
		flash = rgb(255, 231, 105),
	},
	{
		name = "Cosmic",
		minOdds = 400000,
		trauma = 0.92,
		duration = 0.88,
		fov = -7,
		flash = rgb(124, 240, 255),
	},
	{
		name = "Secret",
		minOdds = 8000000,
		trauma = 1,
		duration = 1.01,
		fov = -8,
		flash = rgb(255, 131, 235),
	},
}

local actions: { [string]: Preset } = {
	runeCard = { trauma = 0.17, duration = 0.18 },
	upgrade = { trauma = 0.24, duration = 0.21 },
	upgradeMax = { trauma = 0.42, duration = 0.31 },
	shop = { trauma = 0.45, duration = 0.39 },
	rebirth = { trauma = 0.58, duration = 0.49, fov = 3 },
	ascend = { trauma = 0.76, duration = 0.59, fov = 4.5, flash = rgb(185, 208, 255) },
	transcend = { trauma = 0.98, duration = 0.92, fov = -7.5, flash = rgb(234, 102, 255) },
	unlock = { trauma = 0.43, duration = 0.36 },
	classEquip = { trauma = 0.26, duration = 0.24 },
	galaxyFeed = { trauma = 0.22, duration = 0.21 },
	galaxyEvolve = { trauma = 0.69, duration = 0.59, fov = 3.5, flash = rgb(155, 133, 255) },
	comet = { trauma = 0.47, duration = 0.37 },
	activity = { trauma = 0.15, duration = 0.17 },
	mining = { trauma = 0.19, duration = 0.19 },
	achievement = { trauma = 0.43, duration = 0.34 },
	tree = { trauma = 0.22, duration = 0.22 },
	essence = { trauma = 0.17, duration = 0.18 },
	combo = { trauma = 0.24, duration = 0.25 },
	comboHigh = { trauma = 0.40, duration = 0.33 },
}

return table.freeze({
	rarity = table.freeze(rarity),
	actions = table.freeze(actions),
	defaultEnabled = true,
	defaultIntensity = 1.0,
})
