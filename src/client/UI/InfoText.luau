--!strict
-- Refs 17–18 and capture-13 at 1920x1080: ~625 px projected wall width,
-- ~56 px gradient heading, ~22–34 px white lines and 13–22 px group gaps.
-- Highlights sampled from the guide: cyan (81,218,250), purple (179,66,255),
-- green (118,244,44), orange (255,172,46). InfoBoard owns the gradient,
-- square corners, 1–2 px edge inlays and 1.5–3 px dark text stroke.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local BigNum = require(Shared.Util.BigNum)
local Catalog = require(script.Parent.RuneCatalog)
local Milestone = require(script.Parent.Milestone)
local StatNames = require(script.Parent.StatNames)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

export type Entry = {
	title: string,
	accent: Color3,
	lines: { string },
	columns: number?,
	subtitle: string?,
	breaks: { [number]: boolean }?,
	breakCount: number?,
}

local colors = Kit.colors
local info: { [string]: Entry } = {}
local fmt = BigNum.format
local cyan = Color3.fromRGB(81, 218, 250)
local purple = Color3.fromRGB(179, 66, 255)
local green = Color3.fromRGB(118, 244, 44)
local orange = Color3.fromRGB(255, 172, 46)

local function rich(word: string, color: Color3): string
	return '<font color="#' .. color:ToHex() .. '">' .. word .. "</font>"
end

local function add(
	id: string,
	title: string,
	accent: Color3,
	lines: { string },
	breaks: { number }?
)
	local before: { [number]: boolean } = {}
	if breaks then
		for _, index in breaks do
			before[index] = true
		end
	end
	info[id] = {
		title = title,
		accent = accent,
		lines = lines,
		breaks = before,
		breakCount = if breaks then #breaks else 0,
	}
end

for _, field in Config.Fields do
	local accent = Theme.zones[field.zone].accent
	add(field.id, field.name, accent, {
		"Walk over " .. rich("Essence", cyan) .. " to pick it up. The ring shows your reach.",
		"Each pickup here gives x" .. fmt(field.valueMult) .. " the base field yield!",
		"Keep collecting within " .. fmt(Config.COMBO_TIMEOUT) .. "s to build your " .. rich(
			"Combo",
			orange
		) .. ".",
		"Keep it alive for up to x" .. fmt(Config.COMBO_MAX_MULT) .. " Essence.",
		"Earn Essence to fill the "
			.. rich("Ascension", colors.shards)
			.. " bar, then spend it on upgrades.",
	}, { 3, 5 })
end
info.essence = table.clone(info.pale_field)
info.essence.title = "Essence Collecting"

add("upgrades", "Upgrades", colors.shards, {
	"Spend " .. rich("Essence", cyan) .. " on pickup value, spawn rate, capacity or a wider ring.",
	"Ascend to earn " .. rich("Shards", colors.shards) .. " for magnets and faster rune openings.",
	"Use " .. rich("Buy Max", green) .. " to buy as many levels as you can afford.",
	"On an " .. rich("Island Tree", purple) .. ", buy a linked parent to reveal its next tile.",
	"Open a Tree Portal to buy from the tree screen. Some tiles take two currencies.",
	"On a floor tile, press E or tap to buy. Hold or use Shift to buy Max.",
}, { 4 })

add("ascension", "Ascension", colors.shards, {
	"Earn "
		.. rich(fmt(Config.ASCEND_REQUIREMENT) .. " Essence", cyan)
		.. " in one run to Ascend for the first time!",
	"Each "
		.. rich("Ascension", colors.shards)
		.. " raises the next requirement. Watch the bar at the top.",
	"Ascend for " .. rich("Shards", colors.shards) .. " and spend them on permanent upgrades.",
	"Your run starts over with higher-value Essence tiers as you climb.",
	"Your Essence and its upgrades reset. Retention upgrades can keep some levels.",
}, { 3, 5 })
info.ascend = info.ascension

for _, altar in Config.RuneAltars do
	local first = Catalog.milestones[altar.id][1]
	local requirement = altar.requirement
	add("runes_" .. altar.id, "Runes", altar.color, {
		rich("Runes", cyan) .. " are random drops that stack permanent boosts.",
		if requirement.kind == "free"
			then "Stand in the circle to start opening the " .. rich(altar.name, cyan) .. "!"
			else Milestone.label(requirement)
				.. " to open the "
				.. rich(altar.name, cyan)
				.. ". Stand in its circle to roll.",
		"Open the " .. rich("Runes menu", cyan) .. " to see your drops, chances and boosts.",
		"The more copies you find, the stronger the boost becomes. "
			.. rich("[MAX]", green)
			.. " marks the cap.",
		rich("RPS", cyan) .. " is how many runes you open in a second.",
		rich("Rune Bulk", purple) .. "  >  How many runes you open at once.",
		rich("Rune Speed", cyan) .. "  >  How often you open another batch.",
		rich("Rune Luck", green) .. "  >  Better odds for the rarer runes.",
		rich("Rune Clone", orange) .. "  >  Clones the runes you obtain.",
		if first
			then rich("Milestones", orange) .. " unlock here as you open runes. First up: " .. fmt(
				first.opened
			) .. " opens."
			else "Watch the "
				.. rich("Milestones", orange)
				.. " panel to see what opens here unlock.",
		"Find new runes for the " .. rich("Rune Index", cyan) .. " and stack more Essence boosts.",
	}, { 3, 5, 10 })
end

do
	local lines: { string } = {}
	for _, title in Config.Titles do
		local rank = Formulas.titleRank(title.id)
		lines[rank] = rich(title.name, Theme.readable(title.primary:Lerp(title.secondary, 0.28)))
			.. "  "
			.. Catalog.odds(title.chance)
			.. "  ·  x"
			.. fmt(title.essenceMult)
			.. " Essence"
	end
	info.titles = {
		title = "Titles & Rarities",
		accent = colors.runes,
		lines = lines,
		columns = 2,
		subtitle = "Stand on the "
			.. rich("Roll Pad", cyan)
			.. " to roll a title. Equip it to get its aura and boosts.",
	}
end

do
	local lines: { string } = {}
	for _, class in Config.Classes do
		local sign = if class.bonus.kind == "add" then "+" else "x"
		local gate = if class.requirement.kind == "free"
			then ""
			else " · " .. Milestone.label(class.requirement)
		table.insert(
			lines,
			rich(class.name, Theme.readable(class.primary))
				.. "  >  "
				.. sign
				.. fmt(class.bonus.perLevel)
				.. " "
				.. StatNames[class.bonus.stat]
				.. " per level"
				.. gate
		)
	end
	table.insert(
		lines,
		"Your current " .. rich("Essence", cyan) .. " grows the aura. Your tier changes its colour."
	)
	add("classes", "Classes & Auras", purple, lines, { #lines })
	info.classes.subtitle = "Open "
		.. rich("Classes", colors.classes)
		.. " to choose a class and see its perks."
end

local space = Config.Space
add("galaxy", "Galaxy", colors.galaxy, {
	"Catch stars in the field to collect " .. rich("Stardust", colors.stardust) .. ".",
	"Stand on the " .. rich("Feed Ring", cyan) .. " to turn Stardust into Galaxy XP.",
	"Every Galaxy Level adds +"
		.. fmt(space.GALAXY_ESSENCE_BONUS_PER_LEVEL * 100)
		.. "% to your base Essence multiplier.",
	space.GALAXY_STAGES[1].name
		.. " evolves at level "
		.. space.GALAXY_STAGES[1].maxLevel
		.. ". Earn "
		.. rich("Quasar Cores", colors.quasarCores)
		.. " as you evolve.",
	"Spend Essence and Stardust in the "
		.. rich("Galaxy Tree", purple)
		.. ". New stages open more branches.",
}, { 4 })
info.starfall_isle = info.galaxy

add("stars", "Starfall Field", colors.stardust, {
	"Watch for falling stars! Walk up to one after it lands to grab "
		.. rich("Stardust", colors.stardust)
		.. ".",
	"Each star gives " .. fmt(space.BASE_STARDUST_VALUE) .. " Stardust before boosts.",
	"Up to "
		.. fmt(space.BASE_STAR_CAPACITY)
		.. " stars can be on the field at once before upgrades.",
	"Bring Stardust to the " .. rich("Galaxy Core", cyan) .. " or spend it on the Galaxy Tree.",
}, { 4 })

add("storm_spire", "Storm Charge", colors.energy, {
	"Stand in the " .. rich("Storm Ring", cyan) .. " to gather Energy automatically.",
	"You start with "
		.. fmt(Config.BASE_ENERGY_PER_SECOND)
		.. " "
		.. rich("Energy", colors.energy)
		.. " per second.",
	"Spend it to earn more Energy and Essence or boost your " .. rich("Rune Luck", green) .. ".",
	"Buy " .. rich("Rune Bulk", purple) .. " to open more runes every pulse.",
}, { 3 })

add("lunar_crater", "Moonstone Mining", colors.moonstone, {
	"Get within "
		.. fmt(space.MINE_RANGE)
		.. " studs of a "
		.. rich("Moon Rock", colors.moonstone)
		.. " to mine it automatically.",
	"Each hit gives " .. fmt(space.BASE_MOONSTONE_PER_HIT) .. " Moonstone before upgrades.",
	"It breaks after " .. fmt(space.MOON_NODE_HP) .. " hits and returns in " .. fmt(
		space.MOON_NODE_RESPAWN
	) .. "s.",
	"Use the " .. rich("Lunar Tree", purple) .. " to mine faster and earn more Moonstone per hit.",
}, { 4 })

add("nebula_drift", "Nebula Siphoning", colors.nebulaGas, {
	"Follow the " .. rich("Nebula Wisps", colors.nebulaGas) .. " and get within " .. fmt(
		space.BASE_SIPHON_RANGE
	) .. " studs.",
	"Siphon " .. fmt(space.BASE_NEBULA_PER_SECOND) .. " Nebula Gas per second before boosts.",
	Milestone.label(Theme.zones.nebula_drift.requirement) .. " to start siphoning.",
	"Spend your gas in the "
		.. rich("Nebula Tree", purple)
		.. " to widen your reach and increase yield.",
}, { 4 })

add("comet_reach", "Comet Recovery", colors.cometShards, {
	"A "
		.. rich("Comet", colors.cometShards)
		.. " lands "
		.. fmt(space.COMET_WARNING)
		.. "s after its warning. Head to the marker!",
	"Get within " .. fmt(space.COMET_CLAIM_RANGE) .. " studs before it fades after " .. fmt(
		space.COMET_LIFETIME
	) .. "s.",
	"Claim once per landing for " .. fmt(space.BASE_COMET_VALUE) .. " base Comet Shards.",
	"The "
		.. rich("Comet Tree", purple)
		.. " gives bigger rewards and shorter waits between landings.",
}, { 4 })

add("solar_array", "Solar Charging", colors.solarFlux, {
	"Stand where the mirrors focus the beam to gather "
		.. rich("Solar Flux", colors.solarFlux)
		.. ".",
	"You start with " .. fmt(space.BASE_SOLAR_PER_SECOND) .. " Flux per second.",
	"Spend Flux on the " .. rich("Solar Tree", purple) .. " to earn more from the beam.",
	"Unlock and equip the " .. rich("Solar Class", orange) .. " to boost Flux gain even further.",
}, { 3 })

add("void_singularity", "Void Conversion", colors.voidMatter, {
	"Use the " .. rich("Void Feed", colors.voidMatter) .. " board within " .. fmt(
		space.VOID_FEED_RANGE
	) .. " studs of the pad.",
	"Pick a currency and offer 10%, 50% or 100% of your balance.",
	"More lifetime offerings earn more "
		.. rich("Void Matter", colors.voidMatter)
		.. ". The gains slow as your total grows.",
	"Spend Void Matter in the "
		.. rich("Void Tree", purple)
		.. " to improve your conversion multiplier.",
}, { 3 })

add("constellation_peak", "Constellation Tracing", colors.starlight, {
	"Step on the lit star to start a "
		.. rich("Constellation", colors.starlight)
		.. " across the "
		.. fmt(space.CONSTELLATION_PAD_COUNT)
		.. " pads.",
	"Each correct step lights the next star. Follow the lights to finish!",
	"Complete a figure to earn " .. fmt(space.BASE_STARLIGHT) .. " base Starlight.",
	"Spend Starlight on the " .. rich("Constellation Tree", purple) .. " and late Galaxy tiles.",
}, { 3 })

add("teleport", "Teleport & Lifts", colors.teleport, {
	"Open " .. rich("Teleport", cyan) .. " and choose Go beside your destination.",
	rich("Floor 1", green) .. "  >  Essence, starter runes and the title observatory.",
	rich("Floor 2", cyan) .. "  >  Ascension activities, the Galaxy Core and the Rift.",
	rich("Floor 3", purple) .. "  >  Transcendence activities, richer fields and upper altars.",
	"Step into a " .. rich("Lift Beam", orange) .. " at a floor plaza to travel up or down.",
	"Check a mechanic's sign to see which milestones activate its rewards.",
}, { 2, 5 })

add("transcend", "Transcendence", colors.aether, {
	"Reach " .. fmt(Config.TRANSCEND_MIN_ASCENSIONS) .. " Ascensions and earn " .. fmt(
		Config.TRANSCEND_ESSENCE_REQUIREMENT
	) .. " Essence this run.",
	"Transcend at the "
		.. rich("Rift", purple)
		.. " for Aether, permanent upgrades and upper-floor rewards.",
	"Your Ascensions, Essence, Shards, Energy and their upgrades start over.",
	"Keep your "
		.. rich("Runes, Titles, Classes and Galaxy", cyan)
		.. " along with island balances and tree upgrades.",
}, { 3 })
info.transcendence = info.transcend
info.moon = info.lunar_crater
info.nebula = info.nebula_drift
info.comets = info.comet_reach
info.solar = info.solar_array
info.void = info.void_singularity
info.constellation = info.constellation_peak

return info
