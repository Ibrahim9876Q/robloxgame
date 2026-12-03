--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Catalog = require(script.Parent.RuneCatalog)
local Milestone = require(script.Parent.Milestone)
local StatNames = require(script.Parent.StatNames)
local Theme = require(script.Parent.Theme)

export type Entry = {
	title: string,
	accent: Color3,
	lines: { string },
	columns: number?,
	subtitle: string?,
}
local info: { [string]: Entry } = {}
local fmt = BigNum.format
local function rich(word: string, color: Color3): string
	return '<font color="#' .. color:ToHex() .. '"><b>' .. word .. "</b></font>"
end

local function add(id: string, title: string, accent: Color3, pairs: { { string } })
	local lines: { string } = {}
	for _, pair in pairs do
		table.insert(lines, rich(pair[1], Theme.readable(accent)) .. "  " .. pair[2])
	end
	info[id] = { title = title, accent = accent, lines = lines }
end

for _, field in Config.Fields do
	add(field.id, field.name, Theme.zones[field.zone].accent, {
		{
			"Collect",
			"Move your ring over Essence. Pickups inside it are collected automatically.",
		},
		{
			"Field yield",
			"Each pickup here gives x" .. fmt(field.valueMult) .. " the base field yield.",
		},
		{
			"Combo",
			"Chain pickups within " .. fmt(Config.COMBO_TIMEOUT) .. "s for up to x" .. fmt(
				Config.COMBO_MAX_MULT
			) .. " Essence.",
		},
		{
			"Progress",
			"Essence earned this run fills the Ascension bar. Spend your balance on upgrades.",
		},
	})
end
info.essence = info.pale_field

add("upgrades", "Upgrade Stations", Theme.currencies.shards.color, {
	{ "Essence", "Improve pickup value, spawn rate, field capacity and your collection ring." },
	{ "Shards", "Ascend to buy shard upgrades, including magnets and faster rune openings." },
	{ "Buy Max", "Purchase as many levels as your current balance can cover." },
	{
		"Island trees",
		"Own a linked parent to reveal the next tile. Some tiles spend multiple currencies.",
	},
	{ "Tree controls", "Walk onto a tile and press E or tap it. Hold or use Shift for Max." },
})

add("ascension", "Ascension", Theme.currencies.shards.color, {
	{
		"First ascent",
		"Earn " .. fmt(Config.ASCEND_REQUIREMENT) .. " Essence in this run to Ascend.",
	},
	{ "Next ascent", "The required Essence grows faster with each Ascension. Follow the HUD bar." },
	{ "Shards", "Earn Shards for permanent upgrades that improve your next Essence run." },
	{ "Reset", "Essence and its upgrades restart. Retention upgrades can preserve some levels." },
	{ "Essence tiers", "More Ascensions improve the base value and colour of your Essence." },
})
info.ascend = info.ascension

for _, altar in Config.RuneAltars do
	local pool = Catalog.pools[altar.id]
	local first = Catalog.milestones[altar.id][1]
	add("runes_" .. altar.id, altar.name .. " Altar", altar.color, {
		{
			"Access",
			if altar.requirement.kind == "free"
				then "Open from the start."
				else Milestone.label(altar.requirement) .. ".",
		},
		{
			"Open",
			"Stand inside the circle to open runes from this altar's " .. #pool .. "-rune pool.",
		},
		{ "Luck", "Rarer runes roll first. More Luck raises their chance on each attempt." },
		{ "Bulk & Speed", "Bulk is runes per pulse. Speed shortens pulses. RPS combines both." },
		{
			"Stacks",
			"More copies grow each boost with the square root of your count. [MAX] marks the cap.",
		},
		{
			"Milestones",
			if first
				then fmt(first.opened) .. " opens here grants " .. first.label .. "."
				else "Track opens at this altar on its milestone panel.",
		},
		{
			"Rune Index",
			"Each new rune adds x"
				.. fmt(1 + Config.RUNE_INDEX_BONUS)
				.. " Essence to the index bonus.",
		},
	})
end

do
	local lines: { string } = {}
	for index = 1, #Config.Titles do
		local title = Config.Titles[index]
		local rank = Formulas.titleRank(title.id)
		lines[rank] = rich(title.name, Theme.readable(title.primary:Lerp(title.secondary, 0.28)))
			.. "  "
			.. Catalog.odds(title.chance)
			.. "  ·  x"
			.. fmt(title.essenceMult)
	end
	info.titles = {
		title = "Titles · Base Chances & Essence",
		accent = Theme.rare,
		lines = lines,
		columns = 2,
		subtitle = "Stand on the pad to roll. Equip a title for its aura and Essence boost.",
	}
end

do
	local lines = {}
	for _, class in Config.Classes do
		local sign = if class.bonus.kind == "add" then "+" else "x"
		table.insert(
			lines,
			rich(class.name, Theme.readable(class.primary))
				.. "  "
				.. sign
				.. fmt(class.bonus.perLevel)
				.. " "
				.. StatNames[class.bonus.stat]
				.. (
					if class.requirement.kind == "free"
						then ""
						else " · " .. Milestone.label(class.requirement)
				)
		)
	end
	table.insert(
		lines,
		rich("Aura", Theme.rare)
			.. "  Pick a class from the menu. Current Essence sets aura size and your tier sets its colour."
	)
	info.classes = { title = "Classes & Auras", accent = Theme.rare, lines = lines }
end

local space = Config.Space
add("galaxy", "Galaxy Core", Theme.zones.starfall_isle.accent, {
	{ "Catch stars", "Move through the star field to gather Stardust." },
	{ "Feed the core", "Stand on the feed ring and trade Stardust for Galaxy XP." },
	{
		"Levels",
		"+"
			.. fmt(space.GALAXY_ESSENCE_BONUS_PER_LEVEL * 100)
			.. "% base Essence multiplier for each total Galaxy Level.",
	},
	{
		"Evolve",
		space.GALAXY_STAGES[1].name
			.. " evolves at level "
			.. space.GALAXY_STAGES[1].maxLevel
			.. ".",
	},
	{ "Quasar Cores", "Earn cores as you evolve. Spend them on late Galaxy tree tiles." },
	{ "Galaxy tree", "Spend Essence and Stardust together. New stages reveal stronger branches." },
})
info.starfall_isle = info.galaxy
add("stars", "Starfall Field", Theme.zones.starfall_isle.accent, {
	{ "Catch stars", "Move near falling stars after they land to collect Stardust." },
	{ "Base yield", fmt(space.BASE_STARDUST_VALUE) .. " Stardust per star before upgrades." },
	{
		"Capacity",
		"The field holds up to " .. fmt(space.BASE_STAR_CAPACITY) .. " stars before upgrades.",
	},
	{ "Galaxy feed", "Bring your Stardust to the Core or invest it in Galaxy tree tiles." },
})

add("storm_spire", "Storm Spire", Theme.zones.storm_spire.accent, {
	{ "Storm pad", "Stand inside the storm ring to collect Energy automatically." },
	{ "Base charge", fmt(Config.BASE_ENERGY_PER_SECOND) .. " Energy per second before upgrades." },
	{ "Energy upgrades", "Invest in Energy gain, Essence, Rune Bulk and Rune Luck." },
	{ "Rune Bulk", "Higher bulk opens more runes in every pulse." },
})

add("lunar_crater", "Moonstone Mining", Theme.zones.lunar_crater.accent, {
	{
		"Mine",
		"Stand within "
			.. fmt(space.MINE_RANGE)
			.. " studs of a moon rock to hit it automatically.",
	},
	{
		"Base yield",
		fmt(space.BASE_MOONSTONE_PER_HIT) .. " Moonstone per hit before tree upgrades.",
	},
	{
		"Break",
		"Each rock takes " .. fmt(space.MOON_NODE_HP) .. " hits and respawns after " .. fmt(
			space.MOON_NODE_RESPAWN
		) .. "s.",
	},
	{ "Lunar tree", "Increase Moonstone gain and mining speed on linked tiles." },
})

add("nebula_drift", "Nebula Siphoning", Theme.zones.nebula_drift.accent, {
	{
		"Find a wisp",
		"Follow the drifting clouds and stand within "
			.. fmt(space.BASE_SIPHON_RANGE)
			.. " studs to siphon.",
	},
	{
		"Base yield",
		fmt(space.BASE_NEBULA_PER_SECOND) .. " Nebula Gas per second before upgrades.",
	},
	{ "Nebula tree", "Invest Nebula Gas in yield and siphon range." },
	{ "Progress", Milestone.label(Theme.zones.nebula_drift.requirement) .. " to start siphoning." },
})

add("comet_reach", "Comet Recovery", Theme.zones.comet_reach.accent, {
	{
		"Watch for a warning",
		"A comet lands " .. fmt(space.COMET_WARNING) .. "s after the announcement.",
	},
	{
		"Reach the site",
		"Claim within " .. fmt(space.COMET_CLAIM_RANGE) .. " studs before it fades after " .. fmt(
			space.COMET_LIFETIME
		) .. "s.",
	},
	{
		"Recover shards",
		"Each player can claim the same comet once. Base yield is "
			.. fmt(space.BASE_COMET_VALUE)
			.. " shards.",
	},
	{ "Comet tree", "Boost shard rewards and shorten the time between landings." },
})

add("solar_array", "Solar Charging", Theme.zones.solar_array.accent, {
	{ "Focus ring", "Stand where the mirrors focus the sunbeam to gather Solar Flux." },
	{ "Base charge", fmt(space.BASE_SOLAR_PER_SECOND) .. " Flux per second before upgrades." },
	{ "Solar tree", "Spend Flux on permanent upgrades that strengthen the beam's yield." },
	{ "Solar class", "Once unlocked, equip it in Classes to boost your Flux yield." },
})

add("void_singularity", "Void Conversion", Theme.zones.void_singularity.accent, {
	{
		"Feed",
		"Use the Void Feed board within " .. fmt(space.VOID_FEED_RANGE) .. " studs of the pad.",
	},
	{ "Offer", "Pick a currency, then offer 10%, 50% or 100% of your current balance." },
	{
		"Conversion",
		"Each currency tracks its lifetime offers. Void Matter follows a logarithmic curve.",
	},
	{ "Void tree", "Spend Void Matter to improve the conversion multiplier." },
})

add("constellation_peak", "Constellation Tracing", Theme.zones.constellation_peak.accent, {
	{
		"Trace",
		"Step onto the lit stars in order across the "
			.. fmt(space.CONSTELLATION_PAD_COUNT)
			.. " pads.",
	},
	{ "Follow the lights", "Each correct step reveals the next star of the figure." },
	{
		"Complete a figure",
		"A completed trace awards " .. fmt(space.BASE_STARLIGHT) .. " base Starlight.",
	},
	{ "Starlight", "Spend it in the Constellation tree and on late Galaxy tiles." },
})

add("teleport", "Teleport & Lifts", Color3.fromRGB(91, 169, 255), {
	{ "Teleport", "Open the Teleport menu and choose Go next to any destination." },
	{ "Floor 1", "Start with Essence, starter runes and the title observatory." },
	{ "Floor 2", "Find Ascension activities, the Galaxy Core and the Rift." },
	{ "Floor 3", "Find Transcendence activities, richer fields and the upper altars." },
	{ "Requirements", "Read the milestones next to activities to learn when their rewards start." },
	{ "Lift beams", "Step into a lift at a floor plaza to travel up or down." },
})

add("transcend", "Transcendence", Theme.currencies.aether.color, {
	{
		"The Rift",
		"Reach " .. fmt(Config.TRANSCEND_MIN_ASCENSIONS) .. " Ascensions and earn " .. fmt(
			Config.TRANSCEND_ESSENCE_REQUIREMENT
		) .. " Essence this run.",
	},
	{ "Aether", "Transcend to gain Aether and spend it on upgrades across future runs." },
	{ "Reset", "Ascensions, Essence, Shards, Energy and their upgrades restart." },
	{
		"Carry over",
		"Keep your Runes, Titles, Classes, Galaxy, island balances and tree upgrades.",
	},
	{ "Upper floor", "Transcendence milestones activate advanced Essence fields and activities." },
})
info.transcendence = info.transcend
info.moon = info.lunar_crater
info.nebula = info.nebula_drift
info.comets = info.comet_reach
info.solar = info.solar_array
info.void = info.void_singularity
info.constellation = info.constellation_peak

return info
