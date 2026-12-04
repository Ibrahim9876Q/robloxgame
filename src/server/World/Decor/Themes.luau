--!strict

type Canopy = "blossom" | "crystal" | "spire" | "fan"

export type Theme = {
	name: string,
	leaf: Color3,
	tip: Color3,
	glow: Color3,
	bark: Color3,
	stone: Color3,
	paint: Color3,
	canopy: Canopy,
	props: { string },
}

local Themes = {}
local function theme(name: string, canopy: Canopy, colors: { string }, props: { string }): Theme
	return {
		name = name,
		canopy = canopy,
		leaf = Color3.fromHex(colors[1]),
		tip = Color3.fromHex(colors[2]),
		glow = Color3.fromHex(colors[3]),
		bark = Color3.fromHex(colors[4]),
		stone = Color3.fromHex(colors[5]),
		paint = Color3.fromHex(colors[6]),
		props = props,
	}
end

local palettes: { [string]: Theme } = {
	pale_hollow = theme(
		"Blossom",
		"blossom",
		{ "E56C9E", "FFC3CF", "FFCE83", "79403F", "92777C", "B4454B" },
		{
			"bench",
			"barrels",
			"fence",
			"mushroom",
			"banner",
			"stairs",
			"rune",
			"orb",
			"crate",
			"glyph",
		}
	),
	rune_sanctum = theme(
		"Jade",
		"fan",
		{ "40B794", "A8F5C4", "66FDE4", "4C5440", "578479", "22776F" },
		{ "rune", "glyph", "statue", "orb", "wall", "stairs", "banner", "bench" }
	),
	aura_shrine = theme(
		"Orchid",
		"blossom",
		{ "BA54C9", "FF97DF", "FF98E2", "583966", "946A9C", "AB4189" },
		{ "banner", "orb", "statue", "rune", "mushroom", "glyph", "fence", "bench" }
	),
	storm_spire = theme(
		"Thunder",
		"spire",
		{ "B59D61", "FFE17C", "FFF086", "4B465C", "737482", "857044" },
		{ "orb", "wall", "banner", "stairs", "crate", "rune", "statue", "glyph" }
	),
	starfall_isle = theme(
		"Starlit",
		"blossom",
		{ "BB906C", "FFE2A2", "FFF6AD", "63546C", "9C8273", "986C4B" },
		{ "orb", "statue", "bench", "banner", "barrels", "glyph", "stairs", "fence" }
	),
	twilight_field = theme(
		"Twilight",
		"crystal",
		{ "32B2C4", "80F2EB", "FFAE67", "4A597A", "537584", "275B73" },
		{ "rune", "bench", "banner", "wall", "mushroom", "glyph", "stairs", "crate" }
	),
	lunar_crater = theme(
		"Frostmoon",
		"crystal",
		{ "6F98E1", "D4EDFF", "BDEEFF", "4A5D83", "758AAA", "5674A1" },
		{ "wall", "rune", "glyph", "mushroom", "statue", "crate", "stairs", "orb" }
	),
	nebula_drift = theme(
		"Nebula",
		"fan",
		{ "A661E4", "F59CF0", "FF9FE8", "5E4275", "765783", "8A5198" },
		{ "mushroom", "orb", "rune", "banner", "glyph", "bench", "fence", "statue" }
	),
	comet_reach = theme(
		"Comet",
		"spire",
		{ "4FA4D1", "ADF3FF", "80F7FF", "3F5B78", "577A91", "397E9A" },
		{ "crate", "stairs", "wall", "banner", "bench", "rune", "glyph", "orb" }
	),
	rift = theme(
		"Rift",
		"crystal",
		{ "8744C7", "ED79FF", "FF82EF", "4C365D", "735486", "813E91" },
		{ "rune", "statue", "orb", "glyph", "wall", "banner", "mushroom", "stairs" }
	),
	astral_field = theme(
		"Astral",
		"fan",
		{ "41C4B4", "B2FFF3", "9CFFF2", "3C6B74", "698F9F", "488EA2" },
		{ "glyph", "bench", "fence", "orb", "banner", "stairs", "rune", "crate" }
	),
	solar_array = theme(
		"Solar",
		"fan",
		{ "D98737", "FFDA68", "FFC363", "795340", "9E784D", "B57335" },
		{ "orb", "statue", "glyph", "stairs", "barrels", "banner", "fence", "bench" }
	),
	void_singularity = theme(
		"Void",
		"crystal",
		{ "713CB3", "B989FF", "B576FF", "463351", "625575", "65428B" },
		{ "rune", "orb", "statue", "wall", "glyph", "mushroom", "banner", "stairs" }
	),
	constellation_peak = theme(
		"Constellation",
		"spire",
		{ "768FDB", "DBDFFF", "D4E9FF", "4D507D", "7785A3", "56618C" },
		{ "statue", "banner", "glyph", "orb", "wall", "stairs", "bench", "rune" }
	),
}

local aliases = {
	pale = "pale_hollow",
	blossom = "pale_hollow",
	sakura = "pale_hollow",
	runes = "rune_sanctum",
	jade = "rune_sanctum",
	aura = "aura_shrine",
	storm = "storm_spire",
	starfall = "starfall_isle",
	twilight = "twilight_field",
	lunar = "lunar_crater",
	ice = "lunar_crater",
	nebula = "nebula_drift",
	comet = "comet_reach",
	astral = "astral_field",
	solar = "solar_array",
	void = "void_singularity",
	constellation = "constellation_peak",
	hub1 = "pale_hollow",
	hub2 = "starfall_isle",
	hub3 = "constellation_peak",
} :: { [string]: string }

function Themes.get(id: string, islandId: string?): Theme
	local normalized = string.lower(id):gsub("[%s%-]+", "_")
	return palettes[normalized]
		or palettes[aliases[normalized] or ""]
		or palettes[islandId or ""]
		or palettes.pale_hollow
end

return Themes
