--!strict
-- Rarer runes get their one-in-N checks first. A boost cap includes the baseline
-- multiplier (x1 for unowned runes). Counts and IDs from the previous pools carry over.
local Types = require(script.Parent.Parent.Types)

local function mult(stat: Types.StatId, perStack: number, cap: number): Types.RuneBoost
	return { stat = stat, kind = "mult", perStack = perStack, cap = cap }
end

local function add(stat: Types.StatId, perStack: number, cap: number): Types.RuneBoost
	return { stat = stat, kind = "add", perStack = perStack, cap = cap }
end

local rarityColors = {
	Color3.fromRGB(221, 235, 255),
	Color3.fromRGB(118, 238, 194),
	Color3.fromRGB(109, 191, 255),
	Color3.fromRGB(174, 139, 255),
	Color3.fromRGB(255, 153, 220),
	Color3.fromRGB(255, 184, 107),
	Color3.fromRGB(255, 232, 122),
	Color3.fromRGB(166, 255, 253),
}

local list: { Types.RuneDef } = {}
local function rune(
	altar: Types.RuneAltarId,
	order: number,
	id: string,
	name: string,
	chance: number,
	boosts: { Types.RuneBoost }
)
	table.insert(list, {
		id = id,
		name = name,
		altar = altar,
		chance = chance,
		boosts = boosts,
		order = order,
		color = rarityColors[order],
	})
end

rune("starter", 1, "dawn", "Rune of Dawn", 1, { mult("essenceMult", 0.035, 2.08) })
rune("starter", 2, "ember", "Ember Rune", 5, { mult("spawnSpeed", 0.0028, 1.432) })
rune("starter", 3, "gale", "Gale Rune", 30, { mult("runeSpeed", 0.014, 1.54) })
rune(
	"starter",
	4,
	"afterglow",
	"Afterglow",
	100,
	{ mult("essenceMult", 0.07, 1.81), mult("runeSpeed", 0.0084, 1.27) }
)
rune(
	"starter",
	5,
	"frost",
	"Frost Rune",
	350,
	{ mult("essenceMult", 0.14, 2.62), add("collectRange", 0.35, 4) }
)
rune(
	"starter",
	6,
	"blue_hour",
	"Blue Hour",
	850,
	{ mult("spawnSpeed", 0.063, 1.54), mult("runeDustMult", 0.098, 1.54) }
)
rune(
	"starter",
	7,
	"sunskimmer",
	"Sunskimmer",
	2200,
	{ mult("essenceMult", 0.21, 3.16), mult("runeLuck", 0.035, 1.54) }
)
rune("starter", 8, "first_light", "First Light", 5000, {
	mult("essenceMult", 0.35, 4.78),
	mult("runeSpeed", 0.098, 1.54),
	add("runeBulk", 0.5, 8),
})

rune("advanced", 1, "tide", "Tide Rune", 1, { mult("shardMult", 0.021, 2.08) })
rune("advanced", 2, "verdant", "Verdant Rune", 8, { mult("energyMult", 0.035, 2.62) })
rune(
	"advanced",
	3,
	"dusk",
	"Dusk Rune",
	35,
	{ mult("titleLuck", 0.014, 1.54), add("runeBulk", 0.22, 10) }
)
rune(
	"advanced",
	4,
	"storm",
	"Storm Rune",
	180,
	{ mult("runeLuck", 0.014, 1.81), mult("energyMult", 0.077, 2.62) }
)
rune(
	"advanced",
	5,
	"void",
	"Void Rune",
	1200,
	{ mult("shardMult", 0.21, 3.16), add("runeBulk", 0.35, 12) }
)
rune(
	"advanced",
	6,
	"astral",
	"Astral Rune",
	8000,
	{ mult("essenceMult", 0.91, 5.86), mult("energyMult", 0.126, 3.16) }
)
rune("advanced", 7, "primordial", "Primordial Rune", 40000, {
	mult("titleLuck", 0.35, 3.7),
	mult("shardMult", 0.28, 3.7),
	add("runeBulk", 0.6, 16),
})
rune("advanced", 8, "corona_break", "Corona Break", 100000, {
	mult("energyMult", 0.84, 9.1),
	mult("shardMult", 0.56, 5.86),
	add("runeBulk", 0.8, 22),
})

rune("prime", 1, "orbit_seed", "Orbit Seed", 1, { mult("stardustMult", 0.056, 3.16) })
rune(
	"prime",
	2,
	"magnetar",
	"Magnetar",
	12,
	{ mult("runeLuck", 0.042, 2.62), mult("starSpawnSpeed", 0.042, 1.81) }
)
rune(
	"prime",
	3,
	"night_glass",
	"Night Glass",
	95,
	{ mult("titleLuck", 0.084, 3.16), mult("runeDustMult", 0.07, 2.62) }
)
rune(
	"prime",
	4,
	"starwell",
	"Starwell",
	600,
	{ mult("stardustMult", 0.154, 4.78), mult("galaxyFeedMult", 0.07, 2.35) }
)
rune(
	"prime",
	5,
	"pulsar_echo",
	"Pulsar Echo",
	4800,
	{ mult("runeLuck", 0.21, 4.78), mult("titleLuck", 0.168, 3.7) }
)
rune(
	"prime",
	6,
	"parallax",
	"Parallax",
	33000,
	{ mult("stardustMult", 0.49, 8.02), add("starCapacity", 1.2, 24) }
)
rune("prime", 7, "aphelion", "Aphelion", 220000, {
	mult("runeLuck", 0.56, 7.48),
	mult("titleLuck", 0.42, 5.86),
	mult("essenceMult", 0.7, 5.86),
})
rune("prime", 8, "binary_crown", "Binary Crown", 1000000, {
	mult("stardustMult", 1.26, 13.42),
	mult("runeLuck", 0.84, 10.18),
	mult("titleLuck", 0.7, 8.02),
})

rune("ancient", 1, "relic_dust", "Relic Dust", 1, { mult("essenceMult", 0.063, 4.78) })
rune(
	"ancient",
	2,
	"long_night",
	"Long Night",
	24,
	{ mult("aetherMult", 0.0175, 2.08), mult("runeSpeed", 0.028, 1.54) }
)
rune(
	"ancient",
	3,
	"redshift",
	"Redshift",
	240,
	{ mult("essenceMult", 0.175, 8.02), mult("solarMult", 0.14, 4.78) }
)
rune(
	"ancient",
	4,
	"epoch_shard",
	"Epoch Shard",
	2500,
	{ mult("aetherMult", 0.084, 3.7), mult("shardMult", 0.315, 6.94) }
)
rune(
	"ancient",
	5,
	"fossil_star",
	"Fossil Star",
	35000,
	{ mult("essenceMult", 0.595, 13.42), mult("aetherMult", 0.168, 5.32) }
)
rune(
	"ancient",
	6,
	"graven_sun",
	"Graven Sun",
	480000,
	{ mult("essenceMult", 1.19, 24.76), mult("solarMult", 0.63, 8.56) }
)
rune("ancient", 7, "deep_time", "Deep Time", 6500000, {
	mult("essenceMult", 1.75, 32.86),
	mult("aetherMult", 0.455, 8.56),
	mult("runeLuck", 0.49, 8.02),
})
rune("ancient", 8, "before_stars", "Before the Stars", 50000000, {
	mult("essenceMult", 2.8, 54.46),
	mult("aetherMult", 0.84, 13.42),
	mult("voidMult", 0.525, 6.94),
})

rune("celestial", 1, "sky_thread", "Sky Thread", 1, { mult("starlightMult", 0.084, 5.32) })
rune(
	"celestial",
	2,
	"zenith",
	"Zenith",
	40,
	{ mult("essenceMult", 0.245, 13.42), mult("energyMult", 0.196, 5.86) }
)
rune(
	"celestial",
	3,
	"prismwake",
	"Prismwake",
	600,
	{ mult("aetherMult", 0.126, 4.78), mult("titleLuck", 0.245, 6.94) }
)
rune("celestial", 4, "gravity_loom", "Gravity Loom", 12000, {
	mult("shardMult", 0.56, 9.1),
	mult("moonstoneMult", 0.455, 8.56),
	mult("voidMult", 0.245, 6.94),
})
rune("celestial", 5, "radiant_knot", "Radiant Knot", 240000, {
	mult("runeSpeed", 0.42, 3.7),
	mult("runeLuck", 0.84, 11.26),
	add("runeBulk", 1.6, 48),
})
rune("celestial", 6, "quasar_veil", "Quasar Veil", 3800000, {
	mult("quasarMult", 0.84, 11.26),
	mult("cometMult", 1.12, 13.42),
	mult("nebulaMult", 1.12, 13.42),
})
rune("celestial", 7, "cosmic_horizon", "Cosmic Horizon", 62000000, {
	mult("stardustMult", 1.4, 16.66),
	mult("solarMult", 1.4, 16.66),
	mult("starlightMult", 1.75, 19.9),
	mult("runeDustMult", 1.4, 15.58),
})
rune("celestial", 8, "eventide", "Eventide", 1000000000, {
	mult("essenceMult", 5.6, 97.66),
	mult("aetherMult", 1.4, 22.06),
	mult("runeLuck", 2.1, 27.46),
	mult("titleLuck", 1.4, 15.58),
})

-- Store the reserved baseline share alongside the rune array.
local settings = table.freeze({ BaseProbabilityShare = 0.05 })
local runes = table.freeze(setmetatable(list, settings))
export type RuneList = typeof(runes)
return (runes :: unknown) :: { Types.RuneDef }
