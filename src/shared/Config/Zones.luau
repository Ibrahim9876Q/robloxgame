--!strict
-- Zones unlock automatically when their milestone is reached (never bought). The order is the
-- intended progression path; docs/PHASE8.md has the map layout.
local Types = require(script.Parent.Parent.Types)

local function req(kind: Types.UnlockKind, amount: number, label: string): Types.UnlockRequirement
	return { kind = kind, amount = amount, label = label }
end

local list: { Types.ZoneDef } = {
	{
		id = "pale_hollow",
		name = "The Pale Hollow",
		order = 1,
		requirement = req("free", 0, ""),
		accent = Color3.fromRGB(230, 235, 255),
		island = false,
		description = "Collect essence and Ascend.",
	},
	{
		id = "rune_sanctum",
		name = "Rune Sanctum",
		order = 2,
		requirement = req("lifetimeEssence", 5e6, "Unlocks after collecting 5M Essence"),
		accent = Color3.fromRGB(60, 240, 200),
		island = false,
		description = "Stand in the circle to open runes.",
	},
	{
		id = "aura_shrine",
		name = "Aura Shrine",
		order = 3,
		requirement = req("lifetimeEssence", 2.3e8, "Unlocks after collecting 230M Essence"),
		accent = Color3.fromRGB(255, 90, 210),
		island = false,
		description = "Roll titles and their auras.",
	},
	{
		id = "storm_spire",
		name = "Storm Spire",
		order = 4,
		requirement = req("ascensions", 1, "Unlocks after your 1st Ascension"),
		accent = Color3.fromRGB(255, 225, 60),
		island = false,
		description = "Harvest Energy on the storm pad.",
	},
	{
		id = "starfall_isle",
		name = "Starfall Isle",
		order = 5,
		requirement = req("ascensions", 2, "Unlocks after 2 Ascensions"),
		accent = Color3.fromRGB(255, 236, 140),
		island = true,
		description = "Catch falling stars and feed the Galaxy Core.",
	},
	{
		id = "twilight_field",
		name = "Twilight Field",
		order = 6,
		requirement = req("ascensions", 3, "Unlocks after 3 Ascensions"),
		accent = Color3.fromRGB(255, 140, 80),
		island = false,
		description = "A richer essence field: x25 essence.",
	},
	{
		id = "lunar_crater",
		name = "Lunar Crater",
		order = 7,
		requirement = req("ascensions", 5, "Unlocks after 5 Ascensions"),
		accent = Color3.fromRGB(196, 214, 255),
		island = true,
		description = "Mine moon rock for Moonstone.",
	},
	{
		id = "nebula_drift",
		name = "Nebula Drift",
		order = 8,
		requirement = req("galaxyLevel", 8, "Unlocks at Galaxy Level 8"),
		accent = Color3.fromRGB(255, 110, 220),
		island = true,
		description = "Siphon drifting nebula clouds for Nebula Gas.",
	},
	{
		id = "comet_reach",
		name = "Comet Reach",
		order = 9,
		requirement = req("ascensions", 8, "Unlocks after 8 Ascensions"),
		accent = Color3.fromRGB(110, 235, 255),
		island = true,
		description = "Race to crashed comets for Comet Shards.",
	},
	{
		id = "rift",
		name = "The Rift",
		order = 10,
		requirement = req("ascensions", 10, "Unlocks after 10 Ascensions"),
		accent = Color3.fromRGB(240, 50, 255),
		island = false,
		description = "Transcend for Aether.",
	},
	{
		id = "astral_field",
		name = "Astral Field",
		order = 11,
		requirement = req("transcendences", 1, "Unlocks after your 1st Transcendence"),
		accent = Color3.fromRGB(90, 230, 255),
		island = false,
		description = "The sky field: x10,000 essence.",
	},
	{
		id = "solar_array",
		name = "Solar Array",
		order = 12,
		requirement = req("transcendences", 1, "Unlocks after your 1st Transcendence"),
		accent = Color3.fromRGB(255, 160, 40),
		island = true,
		description = "Charge in the focused sunbeam for Solar Flux.",
	},
	{
		id = "void_singularity",
		name = "Void Singularity",
		order = 13,
		requirement = req("transcendences", 2, "Unlocks after 2 Transcendences"),
		accent = Color3.fromRGB(150, 70, 255),
		island = true,
		description = "Feed the black hole to make Void Matter.",
	},
	{
		id = "constellation_peak",
		name = "Constellation Peak",
		order = 14,
		requirement = req("galaxyLevel", 30, "Unlocks at Galaxy Level 30"),
		accent = Color3.fromRGB(235, 250, 255),
		island = true,
		description = "Trace constellations on the star pads for Starlight.",
	},
}

return table.freeze(list)
