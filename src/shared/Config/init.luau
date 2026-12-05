--!strict
-- Tunable gameplay values. NOTE: replicated to clients — nothing secret here,
-- and the server never trusts a client-reported value from this file.
-- Balance tables live in sibling modules; this module re-exports them.

local Types = require(script.Parent.Types)

local Config = {
	SCHEMA_VERSION = 7, -- active and lifetime Rebirths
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

	-- ascension
	ASCEND_REQUIREMENT = 1e8, -- first Ascension, Essence earned this run
	ASCEND_REQUIREMENT_GROWTH = 13,
	ASCEND_REQUIREMENT_EXPONENT = 1.37,
	ASCEND_TWILIGHT_THRESHOLD = 3,
	ASCEND_TWILIGHT_REQUIREMENT_MULT = 50, -- offsets the richer field and tier from Ascension 3
	ASCEND_TRANSCENDENCE_GROWTH = 1e8, -- offsets permanent income and access to the Astral Field
	ASCEND_SHARD_DIVISOR = 14,
	ASCEND_SHARD_EXPONENT = 0.09, -- a shallow curve keeps shard income usable as Essence requirements grow

	-- transcendence
	TRANSCEND_MIN_ASCENSIONS = 10,
	TRANSCEND_ESSENCE_REQUIREMENT = 2.5e23, -- essence earned this ascension
	TRANSCEND_AETHER_EXPONENT = 1.6, -- base gain = floor((ascensions / minimum)^exp * (1 + log10(essence / requirement)))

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

	-- collection bonuses (multiplicative essence boosts)
	TITLE_INDEX_BONUS = 0.04, -- +4% essence per unique title owned
	RUNE_INDEX_BONUS = 0.05, -- +5% essence per unique rune discovered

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
