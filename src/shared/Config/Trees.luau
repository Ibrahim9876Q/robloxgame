--!strict
-- Legacy catalog. Preserve prices for the V9 profile refund.
-- Rows lead from the entrance into the plaza. Each slot links to any of its listed parents.
local Types = require(script.Parent.Parent.Types)

type Tag = "synergy" | "auto" | "evolve"
type LayoutSlot = { column: number, row: number, parents: { number } }

local layout: { LayoutSlot } = {
	{ column = 0, row = 0, parents = {} },
	{ column = -1, row = 1, parents = { 1 } },
	{ column = 1, row = 1, parents = { 1 } },
	{ column = 0, row = 2, parents = { 2, 3 } },
	{ column = -2, row = 2, parents = { 2 } },
	{ column = 2, row = 2, parents = { 3 } },
	{ column = -3, row = 3, parents = { 5 } },
	{ column = 3, row = 3, parents = { 6 } },
	{ column = -1, row = 4, parents = { 4, 5 } },
	{ column = 1, row = 4, parents = { 4, 6 } },
	{ column = -2, row = 5, parents = { 7, 9 } },
	{ column = 2, row = 5, parents = { 8, 10 } },
	{ column = 0, row = 5, parents = { 9, 10 } },
	{ column = 0, row = 6, parents = { 13 } },
}

-- Existing prerequisite IDs stay in the same order so saved branches remain valid.
local galaxyGrid = {
	Vector2.new(0, 0),
	Vector2.new(-1, 1),
	Vector2.new(1, 1),
	Vector2.new(0, 2),
	Vector2.new(-2, 2),
	Vector2.new(2, 2),
	Vector2.new(-3, 3),
	Vector2.new(3, 3),
	Vector2.new(-1, 3),
	Vector2.new(1, 3),
	Vector2.new(-2, 4),
	Vector2.new(2, 4),
	Vector2.new(0, 5),
	Vector2.new(0, 6),
}
local lunarGrid = {
	Vector2.new(0, 0),
	Vector2.new(-1, 1),
	Vector2.new(1, 1),
	Vector2.new(0, 2),
	Vector2.new(-1, 2),
	Vector2.new(1, 2),
	Vector2.new(-1, 3),
	Vector2.new(1, 3),
	Vector2.new(-1, 4),
	Vector2.new(1, 4),
	Vector2.new(-1, 5),
	Vector2.new(1, 5),
}
local cometGrid = {
	Vector2.new(-2, 0),
	Vector2.new(-2, 1),
	Vector2.new(-1, 1),
	Vector2.new(0, 2),
	Vector2.new(-2, 2),
	Vector2.new(1, 2),
	Vector2.new(-1, 3),
	Vector2.new(2, 3),
	Vector2.new(0, 4),
	Vector2.new(1, 3),
	Vector2.new(1, 5),
	Vector2.new(2, 4),
}

local statLabels: { [Types.StatId]: string } = {
	essenceMult = "Essence",
	collectRange = "collect range",
	stardustMult = "Stardust",
	starSpawnSpeed = "star spawn speed",
	starCapacity = "star capacity",
	galaxyFeedMult = "Galaxy XP per Stardust",
	moonstoneMult = "Moonstone",
	mineSpeed = "ore pickup speed",
	nebulaMult = "Nebula Gas",
	siphonRange = "studs of siphon range",
	cometMult = "Comet Shards",
	cometFrequency = "comet frequency",
	solarMult = "Solar Flux",
	voidMult = "Void Matter",
	starlightMult = "Starlight",
	quasarMult = "Quasar Cores",
	auraPower = "aura power",
}

local list: { Types.TreeNodeDef } = {}

local function cost(currency: Types.CurrencyId, base: number, growth: number): Types.TreeCost
	return { currency = currency, base = base, growth = if growth > 1 then growth * 1.2 else growth }
end

local function addTree(tree: Types.TreeId, mirror: boolean, positions: { Vector2 }?)
	local ids: { string } = {}
	return function(
		id: string,
		name: string,
		stat: Types.StatId,
		perLevel: number,
		maxLevel: number,
		costs: { Types.TreeCost },
		stage: number?,
		tag: Tag?
	)
		local slot = layout[#ids + 1]
		local parents: { string } = {}
		for _, index in slot.parents do
			table.insert(parents, ids[index])
		end
		table.insert(ids, id)
		local additive = stat == "auraPower"
			or stat == "starCapacity"
			or stat == "siphonRange"
			or stat == "collectRange"
		local sign = if additive then "+" else "x"
		local effectPerLevel = if additive then perLevel else perLevel ^ 0.65
		table.insert(list, {
			id = id,
			tree = tree,
			name = name,
			description = string.format(
				"%s%.3g %s per level",
				sign,
				effectPerLevel,
				statLabels[stat]
			),
			grid = if positions
				then positions[#ids]
				else Vector2.new(slot.column * (if mirror then -1 else 1), slot.row),
			requires = parents,
			costs = costs,
			maxLevel = maxLevel,
			effect = {
				stat = stat,
				kind = if additive then "add" else "mult",
				perLevel = effectPerLevel,
			},
			galaxyStage = stage,
			tag = tag,
		})
	end
end

local galaxy = addTree("galaxy", false, galaxyGrid)
-- stylua: ignore start
galaxy("gal_core",     "Stellar Core",    "essenceMult",    1.5,  10, { cost("essence", 2e9, 4), cost("stardust", 20, 2.2) }, 1)
galaxy("gal_starfall", "Starfall",        "starSpawnSpeed", 1.18, 10, { cost("essence", 3e9, 3), cost("stardust", 32, 1.75) }, 1)
galaxy("gal_dust",     "Dense Dust",      "stardustMult",   1.45, 12, { cost("essence", 5e9, 3), cost("stardust", 35, 1.8) }, 1)
galaxy("gal_accrete",  "Accretion",       "galaxyFeedMult", 1.35, 10, { cost("essence", 1e10, 4), cost("stardust", 60, 1.9) }, 1)
galaxy("gal_belt",     "Stellar Belt",    "starCapacity",     5,   6, { cost("essence", 5e11, 4), cost("stardust", 120, 1.8) }, 2)
galaxy("gal_nursery",  "Stellar Nursery", "stardustMult",   1.20,  8, { cost("essence", 8e11, 4), cost("stardust", 220, 1.95) }, 2)
galaxy("gal_collapse", "Core Collapse",   "essenceMult",    2.2,   8, { cost("essence", 5e13, 6), cost("stardust", 900, 2.1) }, 2)
galaxy("gal_pulsar",   "Pulsar",          "starSpawnSpeed", 1.24,  8, { cost("essence", 1e14, 6), cost("stardust", 1.6e3, 2.1) }, 2)
galaxy("gal_spiral",   "Spiral Arms",     "stardustMult",   1.25,  8, { cost("essence", 1e16, 8), cost("stardust", 5e3, 2.2) }, 3)
galaxy("gal_infall",   "Galactic Infall", "galaxyFeedMult", 1.24,  8, { cost("essence", 3e16, 8), cost("stardust", 8e3, 2.2) }, 3)
galaxy("gal_heart",    "Quasar Heart",    "quasarMult",     2,     1, { cost("essence", 1e20, 1), cost("stardust", 6e4, 1), cost("quasarCores", 1, 1) }, 4, "evolve")
galaxy("gal_jet",      "Relativistic Jet", "essenceMult",   1.5,   6, { cost("essence", 4e20, 12), cost("stardust", 1e5, 2.4), cost("starlight", 15, 1.7) }, 4, "synergy")
galaxy("gal_filament", "Cosmic Filament", "stardustMult",   1.32,  6, { cost("essence", 1e20, 11), cost("stardust", 8e5, 2.4), cost("starlight", 25, 1.7) }, 5, "synergy")
galaxy("gal_web",      "Cosmic Web",      "essenceMult",    3,     1, { cost("essence", 8e21, 1), cost("stardust", 3e7, 1), cost("quasarCores", 8, 1), cost("starlight", 200, 1) }, 5, "evolve")

local lunar = addTree("lunar", true, lunarGrid)
local function moon(base: number, growth: number): { Types.TreeCost }
	return { cost("moonstone", base, growth) }
end
lunar("lun_pick",   "Crater Pick",    "moonstoneMult", 1.35, 8, moon(10, 1.8))
lunar("lun_strike", "Quick Strike",   "mineSpeed",     1.14, 7, moon(20, 1.8))
lunar("lun_ore",    "Dense Ore",      "moonstoneMult", 1.28, 6, moon(25, 1.9))
lunar("lun_refine", "Lunar Refinery", "moonstoneMult", 1.45, 6, moon(80, 2.0))
lunar("lun_crush",  "Impact Drill",   "mineSpeed",     1.15, 5, moon(100, 2.0))
lunar("lun_dust",   "Lunar Dust",     "stardustMult",  1.25, 6, moon(120, 2.1), nil, "synergy")
lunar("lun_ridge",  "Crater Ridge",   "moonstoneMult", 1.4,  5, moon(280, 2.1))
lunar("lun_glass",  "Impact Glass",   "essenceMult",   1.25, 5, moon(350, 2.2), nil, "synergy")
lunar("lun_probe",  "Core Probe",     "mineSpeed",     1.16, 4, moon(600, 2.2))
lunar("lun_seam",   "Buried Seam",    "moonstoneMult", 1.6,  5, moon(900, 2.3))
lunar("lun_vent",   "Volatile Seam",  "nebulaMult",    1.35, 5, moon(1600, 2.3), nil, "synergy")
lunar("lun_mantle", "Lunar Mantle",   "moonstoneMult", 1.75, 4, moon(2600, 2.5))

local nebula = addTree("nebula", false)
local function gas(base: number, growth: number): { Types.TreeCost }
	return { cost("nebulaGas", base, growth) }
end
nebula("neb_vial",    "Vapor Vial",       "nebulaMult",   1.4,  8, gas(12, 1.8))
nebula("neb_funnel",  "Drift Funnel",     "siphonRange",  1.5,  6, gas(24, 1.8))
nebula("neb_cloud",   "Dense Cloud",      "nebulaMult",   1.35, 7, gas(32, 1.9))
nebula("neb_diffuse", "Diffusion Lens",   "siphonRange",  2,    5, gas(70, 2.0))
nebula("neb_filter",  "Ion Filter",       "nebulaMult",   1.45, 6, gas(90, 2.0))
nebula("neb_align",   "Particle Stream",  "galaxyFeedMult", 1.2, 6, gas(110, 2.1), nil, "synergy")
nebula("neb_vortex",  "Gas Vortex",       "nebulaMult",   1.5,  5, gas(250, 2.2))
nebula("neb_coat",    "Plasma Coat",      "solarMult",    1.4,  5, gas(350, 2.2), nil, "synergy")
nebula("neb_tether",  "Plasma Tether",    "siphonRange",  2.5,  4, gas(550, 2.2))
nebula("neb_catalyst","Ion Catalyst",     "nebulaMult",   1.6,  5, gas(850, 2.3))
nebula("neb_glow",    "Emission Halo",    "auraPower",    0.02, 4, gas(1300, 2.3), nil, "synergy")
nebula("neb_storm",   "Nebular Storm",    "nebulaMult",   1.8,  4, gas(2200, 2.5))

local comet = addTree("comet", true, cometGrid)
local function ice(base: number, growth: number): { Types.TreeCost }
	return { cost("cometShards", base, growth) }
end
comet("com_fragment", "Ice Fragment",     "cometMult",       1.5,  7, ice(20, 1.8))
comet("com_orbit",    "Short Orbit",      "cometFrequency",  1.2,  5, ice(35, 1.8))
comet("com_crystal",  "Crystal Nucleus",  "cometMult",       1.4,  6, ice(45, 1.9))
comet("com_impact",   "Impact Basin",     "cometMult",       1.55, 6, ice(90, 2.0))
comet("com_trail",    "Tail Beacon",      "cometFrequency",  1.18, 5, ice(125, 2.0))
comet("com_meteor",   "Meteor Shower",    "starSpawnSpeed",  1.18, 5, ice(150, 2.1), nil, "synergy")
comet("com_harpoon",  "Ice Harpoon",      "cometMult",       1.5,  5, ice(320, 2.2))
comet("com_buried",   "Buried Fragments", "moonstoneMult",   1.35, 5, ice(400, 2.2), nil, "synergy")
comet("com_resonance","Orbital Resonance","cometFrequency",  1.17, 4, ice(650, 2.2))
comet("com_ring",     "Debris Ring",      "cometMult",       1.6,  5, ice(950, 2.3))
comet("com_echo",     "Light Echo",       "starlightMult",   1.35, 5, ice(1500, 2.3), nil, "synergy")
comet("com_storm",    "Comet Storm",      "cometMult",       1.9,  4, ice(2500, 2.5))

local solar = addTree("solar", false)
local function flux(base: number, growth: number): { Types.TreeCost }
	return { cost("solarFlux", base, growth) }
end
solar("sol_cell",    "Solar Cell",      "solarMult",    1.35, 8, flux(15, 1.8))
solar("sol_mirror",  "Focus Mirror",    "solarMult",    1.3,  6, flux(30, 1.8))
solar("sol_dish",    "Collector Dish",  "solarMult",    1.32, 6, flux(40, 1.9))
solar("sol_furnace", "Solar Furnace",   "solarMult",    1.45, 6, flux(90, 2.0))
solar("sol_flare",   "Solar Flare",     "essenceMult",  1.3,  5, flux(110, 2.0), nil, "synergy")
solar("sol_ray",     "Ultraviolet Ray", "nebulaMult",   1.35, 5, flux(140, 2.1), nil, "synergy")
solar("sol_panel",   "Tracking Panel",  "solarMult",    1.5,  5, flux(300, 2.1))
solar("sol_sail",    "Solar Sail",      "cometMult",    1.35, 5, flux(420, 2.2), nil, "synergy")
solar("sol_corona",  "Corona Lens",     "solarMult",    1.55, 5, flux(700, 2.2))
solar("sol_arc",     "Helios Arc",      "solarMult",    1.6,  5, flux(950, 2.3))
solar("sol_prism",   "Solar Prism",     "auraPower",    0.025,4, flux(1600, 2.3), nil, "synergy")
solar("sol_dyson",   "Dyson Array",     "solarMult",    1.85, 4, flux(2800, 2.5))

local void = addTree("void", true)
local function matter(base: number, growth: number): { Types.TreeCost }
	return { cost("voidMatter", base, growth) }
end
void("voi_depth",   "Event Horizon",    "voidMult",      1.35, 8, matter(30, 1.7))
void("voi_gravity", "Gravity Well",     "voidMult",      1.3,  6, matter(65, 1.8))
void("voi_shear",   "Tidal Shear",      "voidMult",      1.32, 6, matter(90, 1.85))
void("voi_ring",    "Photon Ring",      "voidMult",      1.45, 6, matter(200, 2.0))
void("voi_bend",    "Bent Light",       "starlightMult", 1.35, 5, matter(275, 2.0), nil, "synergy")
void("voi_rift",    "Micro Rift",       "essenceMult",   1.35, 5, matter(340, 2.1), nil, "synergy")
void("voi_disk",    "Accretion Disk",   "voidMult",      1.52, 5, matter(800, 2.1))
void("voi_lens",    "Gravity Lens",     "galaxyFeedMult",1.25, 5, matter(1050, 2.2), nil, "synergy")
void("voi_warp",    "Space Warp",       "voidMult",      1.56, 5, matter(1800, 2.2))
void("voi_shadow",  "Black Hole Shadow","voidMult",      1.65, 5, matter(2300, 2.3))
void("voi_pulse",   "Dark Pulse",       "solarMult",     1.35, 5, matter(3700, 2.3), nil, "synergy")
void("voi_abyss",   "Abyssal Core",     "voidMult",      1.9,  4, matter(6400, 2.5))

local constellation = addTree("constellation", false)
local function light(base: number, growth: number): { Types.TreeCost }
	return { cost("starlight", base, growth) }
end
constellation("con_atlas",   "Star Atlas",     "starlightMult", 1.4,  8, light(5, 1.8))
constellation("con_pointer", "Polar Pointer",  "starlightMult", 1.3,  6, light(12, 1.8))
constellation("con_trace",   "Bright Trace",   "starlightMult", 1.35, 6, light(16, 1.9))
constellation("con_scope",   "Sky Scope",      "starlightMult", 1.45, 6, light(35, 2.0))
constellation("con_compass", "Star Compass",   "collectRange",  0.5,  5, light(45, 2.0), nil, "synergy")
constellation("con_path",    "Orbital Path",   "starCapacity",  5,    6, light(55, 2.1), nil, "synergy")
constellation("con_map",     "Astral Map",     "starlightMult", 1.5,  5, light(130, 2.1))
constellation("con_bear",    "Great Bear",     "stardustMult",  1.4,  5, light(170, 2.2), nil, "synergy")
constellation("con_crown",   "Northern Crown", "starlightMult", 1.55, 5, light(260, 2.2))
constellation("con_harp",    "Celestial Harp",  "starlightMult", 1.6,  5, light(380, 2.3))
constellation("con_relay",   "Stellar Relay",  "solarMult",     1.35, 5, light(630, 2.3), nil, "synergy")
constellation("con_meridian","Grand Meridian", "starlightMult", 1.85, 4, light(1000, 2.5))
-- stylua: ignore end

return table.freeze(list)
