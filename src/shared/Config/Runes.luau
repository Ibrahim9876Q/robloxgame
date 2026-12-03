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

rune("starter", 1, "dawn", "Rune of Dawn", 1, { mult("essenceMult", 0.05, 3) })
rune("starter", 2, "ember", "Ember Rune", 5, { mult("spawnSpeed", 0.004, 1.8) })
rune("starter", 3, "gale", "Gale Rune", 30, { mult("runeSpeed", 0.02, 2) })
rune(
	"starter",
	4,
	"afterglow",
	"Afterglow",
	100,
	{ mult("essenceMult", 0.1, 2.5), mult("runeSpeed", 0.012, 1.5) }
)
rune(
	"starter",
	5,
	"frost",
	"Frost Rune",
	350,
	{ mult("essenceMult", 0.2, 4), add("collectRange", 0.35, 4) }
)
rune(
	"starter",
	6,
	"blue_hour",
	"Blue Hour",
	850,
	{ mult("spawnSpeed", 0.09, 2), mult("runeDustMult", 0.14, 2) }
)
rune(
	"starter",
	7,
	"sunskimmer",
	"Sunskimmer",
	2200,
	{ mult("essenceMult", 0.3, 5), mult("runeLuck", 0.05, 2) }
)
rune("starter", 8, "first_light", "First Light", 5000, {
	mult("essenceMult", 0.5, 8),
	mult("runeSpeed", 0.14, 2),
	add("runeBulk", 0.5, 8),
})

rune("advanced", 1, "tide", "Tide Rune", 1, { mult("shardMult", 0.03, 3) })
rune("advanced", 2, "verdant", "Verdant Rune", 8, { mult("energyMult", 0.05, 4) })
rune(
	"advanced",
	3,
	"dusk",
	"Dusk Rune",
	35,
	{ mult("titleLuck", 0.02, 2), add("runeBulk", 0.22, 10) }
)
rune(
	"advanced",
	4,
	"storm",
	"Storm Rune",
	180,
	{ mult("runeLuck", 0.02, 2.5), mult("energyMult", 0.11, 4) }
)
rune(
	"advanced",
	5,
	"void",
	"Void Rune",
	1200,
	{ mult("shardMult", 0.3, 5), add("runeBulk", 0.35, 12) }
)
rune(
	"advanced",
	6,
	"astral",
	"Astral Rune",
	8000,
	{ mult("essenceMult", 1.3, 10), mult("energyMult", 0.18, 5) }
)
rune("advanced", 7, "primordial", "Primordial Rune", 40000, {
	mult("titleLuck", 0.5, 6),
	mult("shardMult", 0.4, 6),
	add("runeBulk", 0.6, 16),
})
rune("advanced", 8, "corona_break", "Corona Break", 100000, {
	mult("energyMult", 1.2, 16),
	mult("shardMult", 0.8, 10),
	add("runeBulk", 0.8, 22),
})

rune("prime", 1, "orbit_seed", "Orbit Seed", 1, { mult("stardustMult", 0.08, 5) })
rune(
	"prime",
	2,
	"magnetar",
	"Magnetar",
	12,
	{ mult("runeLuck", 0.06, 4), mult("starSpawnSpeed", 0.06, 2.5) }
)
rune(
	"prime",
	3,
	"night_glass",
	"Night Glass",
	95,
	{ mult("titleLuck", 0.12, 5), mult("runeDustMult", 0.1, 4) }
)
rune(
	"prime",
	4,
	"starwell",
	"Starwell",
	600,
	{ mult("stardustMult", 0.22, 8), mult("galaxyFeedMult", 0.1, 3.5) }
)
rune(
	"prime",
	5,
	"pulsar_echo",
	"Pulsar Echo",
	4800,
	{ mult("runeLuck", 0.3, 8), mult("titleLuck", 0.24, 6) }
)
rune(
	"prime",
	6,
	"parallax",
	"Parallax",
	33000,
	{ mult("stardustMult", 0.7, 14), add("starCapacity", 1.2, 24) }
)
rune("prime", 7, "aphelion", "Aphelion", 220000, {
	mult("runeLuck", 0.8, 13),
	mult("titleLuck", 0.6, 10),
	mult("essenceMult", 1, 10),
})
rune("prime", 8, "binary_crown", "Binary Crown", 1000000, {
	mult("stardustMult", 1.8, 24),
	mult("runeLuck", 1.2, 18),
	mult("titleLuck", 1, 14),
})

rune("ancient", 1, "relic_dust", "Relic Dust", 1, { mult("essenceMult", 0.09, 8) })
rune(
	"ancient",
	2,
	"long_night",
	"Long Night",
	24,
	{ mult("aetherMult", 0.025, 3), mult("runeSpeed", 0.04, 2) }
)
rune(
	"ancient",
	3,
	"redshift",
	"Redshift",
	240,
	{ mult("essenceMult", 0.25, 14), mult("solarMult", 0.2, 8) }
)
rune(
	"ancient",
	4,
	"epoch_shard",
	"Epoch Shard",
	2500,
	{ mult("aetherMult", 0.12, 6), mult("shardMult", 0.45, 12) }
)
rune(
	"ancient",
	5,
	"fossil_star",
	"Fossil Star",
	35000,
	{ mult("essenceMult", 0.85, 24), mult("aetherMult", 0.24, 9) }
)
rune(
	"ancient",
	6,
	"graven_sun",
	"Graven Sun",
	480000,
	{ mult("essenceMult", 1.7, 45), mult("solarMult", 0.9, 15) }
)
rune("ancient", 7, "deep_time", "Deep Time", 6500000, {
	mult("essenceMult", 2.5, 60),
	mult("aetherMult", 0.65, 15),
	mult("runeLuck", 0.7, 14),
})
rune("ancient", 8, "before_stars", "Before the Stars", 50000000, {
	mult("essenceMult", 4, 100),
	mult("aetherMult", 1.2, 24),
	mult("voidMult", 0.75, 12),
})

rune("celestial", 1, "sky_thread", "Sky Thread", 1, { mult("starlightMult", 0.12, 9) })
rune(
	"celestial",
	2,
	"zenith",
	"Zenith",
	40,
	{ mult("essenceMult", 0.35, 24), mult("energyMult", 0.28, 10) }
)
rune(
	"celestial",
	3,
	"prismwake",
	"Prismwake",
	600,
	{ mult("aetherMult", 0.18, 8), mult("titleLuck", 0.35, 12) }
)
rune("celestial", 4, "gravity_loom", "Gravity Loom", 12000, {
	mult("shardMult", 0.8, 16),
	mult("moonstoneMult", 0.65, 15),
	mult("voidMult", 0.35, 12),
})
rune("celestial", 5, "radiant_knot", "Radiant Knot", 240000, {
	mult("runeSpeed", 0.6, 6),
	mult("runeLuck", 1.2, 20),
	add("runeBulk", 1.6, 48),
})
rune("celestial", 6, "quasar_veil", "Quasar Veil", 3800000, {
	mult("quasarMult", 1.2, 20),
	mult("cometMult", 1.6, 24),
	mult("nebulaMult", 1.6, 24),
})
rune("celestial", 7, "cosmic_horizon", "Cosmic Horizon", 62000000, {
	mult("stardustMult", 2, 30),
	mult("solarMult", 2, 30),
	mult("starlightMult", 2.5, 36),
	mult("runeDustMult", 2, 28),
})
rune("celestial", 8, "eventide", "Eventide", 1000000000, {
	mult("essenceMult", 8, 180),
	mult("aetherMult", 2, 40),
	mult("runeLuck", 3, 50),
	mult("titleLuck", 2, 28),
})

return table.freeze(list)
