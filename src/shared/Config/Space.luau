--!strict
-- Phase 8 space activity balance. Agent 1 owns the numbers (tune with tests/sim); other agents
-- read them. See docs/PHASE8.md.

local Space = {
	-- Starfall Isle: stars fall onto the star field (Workspace.World.Fields/star_field) and are
	-- collected like essence. Stardust is fed into the Galaxy Core on the feed ring.
	BASE_STARDUST_VALUE = 1,
	BASE_STAR_INTERVAL = 0.8,
	MIN_STAR_INTERVAL = 0.15,
	BASE_STAR_CAPACITY = 18,
	MAX_STAR_CAPACITY = 150,
	STAR_CHAIN_WINDOW = 5,
	STAR_CHAIN_STEP_DISTANCE = 12,
	STAR_CHAIN_BONUS_AT = 3,
	STAR_CHAIN_MAX = 6,
	STAR_CHAIN_STEP_BONUS = 0.25,

	-- Galaxy Core: feeding converts stardust to xp (xp = stardust * galaxyFeedMult). Each level
	-- needs xpBase * xpGrowth^level. At maxLevel the stage can Evolve: level -> 0, stage + 1,
	-- grants quasarCores and opens the next ring of the galaxy tree.
	GALAXY_STAGES = table.freeze({
		{ name = "Dust Cloud", maxLevel = 10, xpBase = 55, xpGrowth = 1.43, quasar = 1 },
		{ name = "Protostar Nebula", maxLevel = 15, xpBase = 300, xpGrowth = 1.28, quasar = 3 },
		{ name = "Spiral Galaxy", maxLevel = 20, xpBase = 9e4, xpGrowth = 1.28, quasar = 8 },
		{ name = "Quasar Heart", maxLevel = 25, xpBase = 1.5e6, xpGrowth = 1.27, quasar = 20 },
		{ name = "Cosmic Web", maxLevel = 30, xpBase = 3.5e6, xpGrowth = 1.28, quasar = 50 },
	}),
	GALAXY_ESSENCE_BONUS_PER_LEVEL = 0.025, -- multiplier = 1 + this * total galaxy level

	-- Lunar Crater: collect one load per node and walk it to the refinery.
	MOON_NODE_COUNT = 10,
	MOON_NODE_RESPAWN = 12, -- seconds
	MOON_CARRY_CAPACITY = 4,
	MOON_REFINE_RANGE = 10,
	MOON_ORE_GRADE = 3,
	BASE_MOONSTONE_PER_HIT = 1, -- stable input to the existing upgrade stat
	BASE_MINE_INTERVAL = 0.35,
	MIN_MINE_INTERVAL = 0.12,
	MINE_RANGE = 10, -- studs from node centre

	-- Nebula Drift: wisps drift through the drift field; stand within siphonRange to drain them
	BASE_NEBULA_PER_SECOND = 2,
	BASE_SIPHON_RANGE = 9,
	NEBULA_WISP_COUNT = 8,

	-- Comet Reach: a comet is announced, lands COMET_WARNING later, can be claimed for COMET_LIFETIME
	BASE_COMET_INTERVAL = 45,
	MIN_COMET_INTERVAL = 12,
	COMET_WARNING = 4,
	COMET_LIFETIME = 15,
	COMET_CLAIM_RANGE = 12,
	BASE_COMET_VALUE = 25,
	COMET_STABILIZE_TIME = 1.25,
	COMET_HOT_WINDOW = 6,
	COMET_HOT_MULTIPLIER = 2,

	-- Solar Array: stand in the focus (Workspace.World.Pads/SolarFocus) to charge
	BASE_SOLAR_PER_SECOND = 3,

	-- Void Singularity pays the increase in log10(1 + lifetime fed) ^ VOID_EXPONENT per currency.
	VOID_EXPONENT = 2.2,
	VOID_FEED_RANGE = 16, -- studs from the feed pad centre
	VOID_FEEDABLE = table.freeze({
		"essence",
		"shards",
		"energy",
		"runeDust",
		"stardust",
		"moonstone",
		"nebulaGas",
	}),

	-- Constellation Peak: step on the lit pads in order; completing a figure gives starlight
	CONSTELLATION_PAD_COUNT = 9,
	BASE_STARLIGHT = 5,

	-- Aura power from current essence: clamp(log10(1 + essence) / AURA_POWER_LOG_CAP, 0, 1) + auraPower stat
	AURA_POWER_LOG_CAP = 60,
	AURA_MIN_SCALE = 0.7, -- aura size at power 0
	AURA_MAX_SCALE = 2.2, -- at power 1

	-- Upgrade tree plazas: tiles at anchor.CFrame * (grid.X * spacing.X, 0, grid.Y * spacing.Y)
	TREE_TILE_SPACING = Vector2.new(15, 12),
	TREE_TILE_SIZE = Vector2.new(12, 8),
	TREE_BUY_RANGE = 60, -- studs from the center of the tree's rows
}

return table.freeze(Space)
