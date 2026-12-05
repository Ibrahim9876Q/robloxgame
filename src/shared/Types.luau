--!strict
-- Shared type definitions. Every shape that crosses the client/server boundary or is saved
-- lives here so all systems agree. Owned by the lead (Claude); ask before changing.

-- Big numbers: mantissa in [1, 10) (or 0) times 10^exponent. See Util/BigNum.luau.
export type BigNum = { m: number, e: number }

export type CurrencyId =
	"essence"
	| "shards"
	| "energy"
	| "runeDust"
	| "aether"
	-- phase 8 space currencies (see docs/PHASE8.md)
	| "stardust" -- Starfall Isle: collect falling stars, feed the Galaxy Core
	| "moonstone" -- Lunar Crater: mine moon rock nodes
	| "nebulaGas" -- Nebula Drift: siphon drifting gas clouds
	| "cometShards" -- Comet Reach: reach crashed comets before they fade
	| "solarFlux" -- Solar Array: charge in the focused sunbeam
	| "voidMatter" -- Void Singularity: feed currencies into the black hole
	| "starlight" -- Constellation Peak: trace constellations on star pads
	| "quasarCores" -- earned each time the Galaxy Core evolves

-- ---------- config definitions (Config/*.luau) ----------

export type CurrencyDef = {
	id: CurrencyId,
	name: string,
	color: Color3,
	icon: string, -- short glyph used until real icons exist
	order: number,
}

export type EssenceTierDef = {
	index: number,
	name: string,
	color: Color3, -- core colour
	accent: Color3, -- secondary colour for particles/gradients
	valueMult: number,
	ascensionsRequired: number,
}

-- How an upgrade changes a stat. "mult": stat *= perLevel^level. "add": stat += perLevel*level.
-- "unlock": level >= 1 turns a feature on (perLevel unused).
export type UpgradeEffect = {
	stat: StatId,
	kind: "mult" | "add" | "unlock",
	perLevel: number,
}

export type UpgradeBoardId = "essence" | "ascension" | "energy" | "rune" | "transcend"

export type UpgradeDef = {
	id: string,
	board: UpgradeBoardId,
	name: string,
	description: string,
	currency: CurrencyId,
	baseCost: number,
	costGrowth: number, -- cost(level) = baseCost * costGrowth^level
	maxLevel: number,
	effect: UpgradeEffect,
	order: number,
}

export type ZoneId =
	"pale_hollow"
	| "rune_sanctum"
	| "aura_shrine"
	| "storm_spire"
	| "twilight_field"
	| "rift"
	| "astral_field"
	| "starfall_isle"
	| "lunar_crater"
	| "nebula_drift"
	| "comet_reach"
	| "solar_array"
	| "void_singularity"
	| "constellation_peak"

-- A progression milestone (never a payment). Zones and classes unlock automatically on the
-- server the moment the requirement is met. "lifetimeEssence" compares data.essenceLifetime,
-- "galaxyLevel" compares Formulas.galaxyTotalLevel(data.galaxy), "treeNodes" counts tree nodes
-- owned (level >= 1) across every tree.
export type UnlockKind =
	"free"
	| "lifetimeEssence"
	| "ascensions"
	| "transcendences"
	| "galaxyLevel"
	| "treeNodes"

export type UnlockRequirement = {
	kind: UnlockKind,
	amount: number,
	label: string, -- shown on gates/cards: "Unlocks after 2 Ascensions"
}

export type ZoneDef = {
	id: ZoneId,
	name: string,
	order: number,
	requirement: UnlockRequirement,
	accent: Color3,
	island: boolean, -- true for the phase 8 floating space islands
	description: string, -- one line for the gate sign / zone banner
	floor: number, -- phase 9: 1 = ground (free/early), 2 = ascension floor, 3 = transcendence floor
}

-- ---------- phase 8: upgrade trees, galaxy, classes ----------

export type TreeId = "galaxy" | "lunar" | "nebula" | "comet" | "solar" | "void" | "constellation"

-- Every cost of a node is paid together (e.g. essence AND stardust).
-- cost(level) = base * growth^level for each entry.
export type TreeCost = { currency: CurrencyId, base: number, growth: number }

export type TreeNodeDef = {
	id: string,
	tree: TreeId,
	name: string,
	description: string,
	grid: Vector2, -- (column, row) on the tree plaza; (0, 0) is the plaza centre, +row = away from the entrance
	requires: { string }, -- parent node ids; the node is buyable once ANY parent has level >= 1 (empty = root)
	costs: { TreeCost },
	maxLevel: number,
	effect: UpgradeEffect,
	galaxyStage: number?, -- Galaxy Core stage needed to buy (galaxy tree only)
	tag: ("synergy" | "auto" | "evolve")?, -- optional badge shown on the tile
}

export type GalaxyState = {
	stage: number, -- 1 = Dust Cloud ... Config.Space.GALAXY_STAGES
	level: number, -- 0 .. stage's maxLevel
	xp: BigNum, -- stardust fed toward the next level
}

export type ClassId =
	"wanderer"
	| "demon"
	| "arcanist"
	| "celestial"
	| "prism"
	| "solar"
	| "abyssal"

export type ClassDef = {
	id: ClassId,
	name: string,
	description: string,
	requirement: UnlockRequirement,
	bonus: UpgradeEffect, -- small passive while the class is selected
	primary: Color3,
	secondary: Color3,
	styleNotes: string, -- art direction for Effects/ClassAura
	order: number,
}

export type FieldDef = {
	id: string,
	name: string,
	zone: ZoneId,
	valueMult: number,
}

-- ---------- phase 9: five rune altars (see docs/PHASE9.md) ----------

export type RuneAltarId = "starter" | "advanced" | "prime" | "ancient" | "celestial"

export type RuneAltarDef = {
	id: RuneAltarId,
	name: string, -- "Starter Rune"
	order: number,
	zone: ZoneId, -- where the altar stands
	requirement: UnlockRequirement, -- "free" for the starter altar
	color: Color3,
	secondary: Color3,
	description: string, -- one line for the explanation board
}

-- One boost of a rune. "mult": stat *= min(cap, 1 + perStack * sqrt(count)).
-- "add": stat += min(cap, floor(perStack * sqrt(count))). The UI shows [MAX] once the cap is hit.
export type RuneBoost = {
	stat: StatId,
	kind: "mult" | "add",
	perStack: number,
	cap: number,
}

export type RuneDef = {
	id: string,
	name: string,
	altar: RuneAltarId,
	chance: number, -- 1 in chance, within its altar's pool
	boosts: { RuneBoost }, -- 1-4 boosts, rarer runes have more and bigger ones
	color: Color3,
	order: number,
}

-- Milestones per altar, by runes opened at that altar.
-- kind "unlockRune": reveals/unlocks a hidden rune (runeId) in that altar's pool.
export type RuneMilestoneDef = {
	altar: RuneAltarId,
	opened: number,
	kind: "mult" | "add" | "unlockRune",
	stat: StatId?, -- for mult/add
	amount: number, -- for mult/add
	runeId: string?, -- for unlockRune
	label: string, -- "x1.25 Rune Bulk", "Unlocks Ancient Rune"
}

export type TitleDef = {
	id: string,
	name: string,
	chance: number, -- 1 in chance
	essenceMult: number,
	primary: Color3,
	secondary: Color3,
	auraDescription: string, -- art direction for Effects/Aura
	order: number,
}

-- Every derived stat. Systems never read upgrade levels directly; they read stats.
export type StatId =
	"essenceMult"
	| "spawnSpeed" -- divides the spawn interval
	| "spawnAmount"
	| "fieldCapacity"
	| "collectRange"
	| "walkSpeed"
	| "shardMult"
	| "magnetLevel"
	| "keepSpawnUpgrades"
	| "runeSpeed"
	| "runeBulk"
	| "runeLuck"
	| "runeDustMult"
	| "energyMult"
	| "titleLuck"
	| "aetherMult"
	| "keepEssenceUpgrades"
	| "autoAscend"
	| "titleIndex" -- collection bonus from unique titles (display in multipliers)
	| "runeIndex" -- collection bonus from unique runes (display in multipliers)
	-- phase 8
	| "stardustMult"
	| "starSpawnSpeed" -- divides the star spawn interval
	| "starCapacity" -- add
	| "galaxyFeedMult" -- xp per stardust fed
	| "moonstoneMult"
	| "mineSpeed" -- divides the mining hit interval
	| "nebulaMult"
	| "siphonRange" -- add, studs
	| "cometMult"
	| "cometFrequency" -- divides the comet interval
	| "solarMult"
	| "voidMult"
	| "starlightMult"
	| "quasarMult"
	| "auraPower" -- add, extra aura size on top of the essence-driven size

-- ---------- saved player data ----------

export type PlayerData = {
	schemaVersion: number,
	currencies: { [CurrencyId]: BigNum },
	essenceThisAscension: BigNum, -- drives the Ascension/Transcendence requirement
	essenceLifetime: BigNum,
	upgrades: { [string]: number }, -- upgrade id -> level
	ascensions: number,
	transcendences: number,
	zones: { [string]: boolean }, -- ZoneId -> unlocked
	runes: { [string]: number }, -- rune id -> times opened
	runesOpenedTotal: number,
	titles: { [string]: number }, -- title id -> times rolled
	equippedTitle: string?,
	titleRolls: number,
	settings: {
		autoRoll: boolean,
		reducedEffects: boolean,
		hideOtherAuras: boolean,
		autoAscend: boolean,
		screenShake: boolean,
		screenShakeIntensity: number, -- normalized to 0..1
	},
	lastOnline: number, -- os.time()
	playTime: number, -- seconds
	-- schema 2 (phase 8)
	trees: { [string]: number }, -- tree node id -> level
	ascensionTree: { [string]: true }, -- permanent Ascension Tree purchases
	galaxy: GalaxyState,
	classId: ClassId,
	classes: { [string]: boolean }, -- ClassId -> unlocked
	counters: { [string]: number }, -- lifetime activity counts: starsCollected, nodesMined, cometsClaimed, constellations, evolutions
	-- schema 3 (phase 9)
	runeAltars: { [string]: { opened: number, seconds: number } }, -- RuneAltarId -> runes opened there, seconds spent opening
	bestTitleRank: number, -- highest title rarity rank reached (index into Config.Titles by rarity), 0 = none
	-- schema 4 (phase 10)
	tokens: number, -- Star Tokens (premium-ish currency, also earned over time)
	tokenTick: number, -- os.time() of the last free token grant
	achievements: { [string]: number }, -- achievement id -> level reached
	pinnedCurrencies: { [string]: boolean }, -- CurrencyId -> pinned on the HUD stack (Stats menu)
	rebirths: number, -- rebirth count within the current Ascension
	rebirthsLifetime: number, -- achievements and leaderboard total
}

export type RebirthResult = {
	count: number,
	rebirths: number,
	rebirthsLifetime: number,
	points: BigNum,
}

export type AscensionResult = { ascensions: number, tier: number, multiplier: number }

-- Private persistence fields. The state snapshot sends PlayerData only.
export type ProfileData = PlayerData & {
	purchases: { [string]: number }, -- ProcessReceipt PurchaseId -> Unix grant time
	robuxSpent: number,
	offlineEssencePending: BigNum?, -- baseline award awaiting the 2x Essence ownership check
}

-- ---------- derived stats (Stats.compute) ----------

export type DerivedStats = {
	essenceTier: number, -- index into Config.EssenceTiers
	essenceValue: BigNum, -- per essence on a x1 field, all multipliers applied
	spawnInterval: number, -- seconds between spawns
	spawnAmount: number,
	fieldCapacity: number,
	collectRange: number, -- studs
	walkSpeed: number,
	magnetInterval: number?, -- seconds between auto-collects, nil = no magnet
	rebirthCount: number, -- rebirths affordable right now
	rebirthPointGain: BigNum, -- rebirth points those rebirths would give
	rebirthRequirement: BigNum, -- Essence needed for the next single rebirth
	ascensionMultiplier: number, -- current permanent Ascension boost
	nextAscensionMultiplier: number, -- boost after the next Ascension
	canAscend: boolean,
	ascendRequirement: BigNum,
	aetherGain: BigNum, -- aether a Transcendence would give right now
	canTranscend: boolean,
	energyPerSecond: BigNum,
	runeInterval: number, -- seconds between rune opens
	runeBulk: number, -- runes per open
	runeLuck: number,
	runeDustMult: number,
	titleLuck: number,
	titleRollCooldown: number,
	keepSpawnUpgrades: boolean,
	keepEssenceUpgrades: boolean,
	autoAscendUnlocked: boolean,
	multipliers: { [StatId]: number }, -- every final stat multiplier, for the Stats panel
	-- phase 8
	space: SpaceStats,
	auraPower: number, -- 0..1 from current essence (log scale) + auraPower stat; drives aura size
}

export type SpaceStats = {
	stardustValue: BigNum, -- per star collected
	starSpawnInterval: number,
	starCapacity: number,
	galaxyFeedMult: number,
	moonstonePerHit: BigNum,
	mineInterval: number, -- seconds between mining hits while in range
	nebulaPerSecond: BigNum, -- while siphoning a cloud
	siphonRange: number,
	cometValue: BigNum, -- per comet claimed
	cometInterval: number, -- seconds between comet crashes
	solarPerSecond: BigNum, -- while standing in the sunbeam focus
	voidMult: number, -- void matter conversion multiplier
	starlightPerConstellation: BigNum,
	quasarPerEvolve: BigNum,
}

-- What the server replicates to each client (Net "StateSnapshot").
export type ClientState = {
	data: PlayerData,
	stats: DerivedStats,
	serverTime: number,
}

-- ---------- essence instances (Net essence events) ----------

export type EssenceSpawn = {
	id: number,
	field: string,
	position: Vector3,
	tier: number,
}

export type UpgradeBuyAmount = "one" | "max"

-- ---------- phase 8 space activities (Net resource events) ----------

-- Stars (Starfall Isle) and nebula wisps (Nebula Drift) spawn per player like essences.
export type ResourceKind = "star" | "nebula"

export type ResourceSpawn = {
	id: number,
	kind: ResourceKind,
	position: Vector3,
	velocity: Vector3?, -- nebula wisps drift; stars fall to `position` and rest there
}

return nil
