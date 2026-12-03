--!strict
-- Shared type definitions. Every shape that crosses the client/server boundary or is saved
-- lives here so all systems agree. Owned by the lead (Claude); ask before changing.

-- Big numbers: mantissa in [1, 10) (or 0) times 10^exponent. See Util/BigNum.luau.
export type BigNum = { m: number, e: number }

export type CurrencyId = "essence" | "shards" | "energy" | "runeDust" | "aether"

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

export type ZoneDef = {
	id: ZoneId,
	name: string,
	order: number,
	cost: number, -- 0 = free
	currency: CurrencyId,
	ascensionsRequired: number,
	accent: Color3,
}

export type FieldDef = {
	id: string,
	name: string,
	zone: ZoneId,
	valueMult: number,
}

export type RuneDef = {
	id: string,
	name: string,
	chance: number, -- 1 in chance
	stat: StatId,
	perStack: number, -- boost = 1 + perStack * sqrt(count)  (for "add" stats: perStack * sqrt(count))
	color: Color3,
	order: number,
}

export type RuneMilestoneDef = {
	totalOpened: number,
	stat: StatId,
	kind: "mult" | "add",
	amount: number,
	label: string,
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

-- ---------- saved player data ----------

export type PlayerData = {
	schemaVersion: number,
	currencies: { [CurrencyId]: BigNum },
	essenceThisAscension: BigNum, -- drives Ascension requirement and shard gain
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
	},
	lastOnline: number, -- os.time()
	playTime: number, -- seconds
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
	shardGain: BigNum, -- shards an Ascension would give right now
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

return nil
