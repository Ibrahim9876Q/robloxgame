--!strict
-- Tunable gameplay values. NOTE: replicated to clients — nothing secret here,
-- and the server never trusts a client-reported value from this file.
-- Balance tables live in sibling modules; this module re-exports them.

local Types = require(script.Parent.Types)

local stackingLimits: { [string]: { knee: number, exponent: number } } = {
	essenceMult = { knee = 500, exponent = 0.7 },
	energyMult = { knee = 12, exponent = 0.6 },
	shardMult = { knee = 8, exponent = 0.6 },
	runeLuck = { knee = 6, exponent = 0.65 },
	runeSpeed = { knee = 4, exponent = 0.65 },
	runeDustMult = { knee = 8, exponent = 0.6 },
	titleLuck = { knee = 8, exponent = 0.6 },
	stardustMult = { knee = 20, exponent = 0.65 },
	galaxyFeedMult = { knee = 8, exponent = 0.65 },
	aetherMult = { knee = 8, exponent = 0.6 },
}

local ascensionMilestones = table.freeze({
	2.7e10,
	6.6e12,
	6.25e14,
	3.4e15,
	2.4e16,
	7.85e16,
	1.15e18,
	3.32e18,
	1.34e19,
	3e19,
	4.2e19,
})

local Config = {
	SCHEMA_VERSION = 9, -- single Ascension Tree, old tree refunds
	AUTOSAVE_INTERVAL = 60,

	-- Studio-only chat cheats (Systems/DevChat) work for these user ids. Never active live.
	DEV_USER_IDS = table.freeze({ 1253119167 }),

	-- essence
	BASE_ESSENCE_VALUE = 3,
	BASE_SPAWN_INTERVAL = 1.25, -- seconds
	MIN_SPAWN_INTERVAL = 0.08,
	BASE_SPAWN_AMOUNT = 1,
	BASE_FIELD_CAPACITY = 25,
	MAX_FIELD_CAPACITY = 400, -- hard cap for performance
	BASE_COLLECT_RANGE = 8, -- studs
	BASE_WALK_SPEED = 18,
	COLLECT_RANGE_TOLERANCE = 6, -- extra studs the server allows for latency
	MAGNET_BASE_INTERVAL = 5, -- seconds at magnet level 1
	MAGNET_STEP = 0.4, -- seconds removed per extra magnet level
	MAGNET_COLLECT_COUNT = 8, -- essences grabbed per magnet pulse

	-- Essence earned within the current Ascension. Index is the next Ascension.
	ASCEND_REQUIREMENT = ascensionMilestones[1],
	ASCEND_MILESTONE_REQUIREMENTS = ascensionMilestones,
	ASCEND_REQUIREMENT_GROWTH = 3.2,
	ASCEND_REQUIREMENT_EXPONENT = 1.45,
	ASCEND_LATER_ERA_OPENING = 1.45e24,
	ASCEND_LATER_ERA_BASE = 2.6e24,
	ASCEND_LATER_ERA_GROWTH = 1.27,
	PRESTIGE_ERA_GROWTH = 13,

	-- transcendence
	TRANSCEND_MIN_ASCENSIONS = 11,
	TRANSCEND_ESSENCE_REQUIREMENT = 5.8e19, -- first Transcendence, earned within the current Ascension
	TRANSCEND_LATER_ERA_BASE = 2.2e26,
	TRANSCEND_AETHER_EXPONENT = 1.6,

	-- energy / runes / titles
	BASE_ENERGY_PER_SECOND = 1,
	BASE_RUNE_INTERVAL = 0.65, -- seconds per open
	MIN_RUNE_INTERVAL = 0.05,
	BASE_RUNE_BULK = 1,
	BASE_TITLE_COOLDOWN = 3, -- seconds between rolls
	MIN_TITLE_COOLDOWN = 0.5,
	RARE_TITLE_TOAST_ODDS = 10_000,
	TITLE_ANNOUNCEMENT_ODDS = 1_000_000,
	ULTRA_RARE_TITLE_ODDS = 25_000_000,
	ULTRA_RARE_TITLE_LUCK_KNEE = 10_000,
	ULTRA_RARE_TITLE_LUCK_LIMIT = 100_000,

	-- collect combo: each pickup within COMBO_TIMEOUT of the last adds 1 to the combo.
	-- essence multiplier = min(COMBO_MAX_MULT, 1 + COMBO_MULT_PER_LOG * log10(1 + combo))
	COMBO_TIMEOUT = 2.5,
	COMBO_MULT_PER_LOG = 0.6,
	COMBO_MAX_MULT = 3,
	COMBO_RANKS = table.freeze({
		{ combo = 0, rank = "F" },
		{ combo = 10, rank = "D" },
		{ combo = 25, rank = "C" },
		{ combo = 50, rank = "B" },
		{ combo = 100, rank = "A" },
		{ combo = 250, rank = "S" },
		{ combo = 500, rank = "SS" },
		{ combo = 1000, rank = "SSS" },
	}),

	-- collection bonuses (additive within each collection)
	TITLE_INDEX_BONUS = 0.025, -- +2.5% essence per unique title owned
	RUNE_INDEX_BONUS = 0.03, -- +3% essence per unique rune discovered

	-- Keep earned feedback loops from multiplying unchecked. Paid perks apply afterwards.
	STACKING_LIMITS = table.freeze(stackingLimits),
	LATE_ESSENCE_STACKING_LIMIT = table.freeze({ knee = 1e17, exponent = 0.38 }),

	-- offline earnings
	OFFLINE_CAP_SECONDS = 8 * 3600,
	OFFLINE_RATE = 0.25, -- fraction of estimated active income

	Currencies = require(script.Currencies),
	EssenceTiers = require(script.EssenceTiers),
	Upgrades = require(script.Upgrades),
	Zones = require(script.Zones),
	Fields = require(script.Fields),
	Runes = require(script.Runes),
	RuneMilestones = require(script.RuneMilestones),
	Titles = require(script.Titles),
	-- phase 8
	Trees = require(script.Trees),
	Classes = require(script.Classes),
	Space = require(script.Space),
	-- phase 9
	RuneAltars = require(script.RuneAltars),
	Rebirth = require(script.Rebirth),
}

export type Config = typeof(Config)

-- keep Types referenced so the analyzer links the definitions
local _ = Types

return table.freeze(Config)
