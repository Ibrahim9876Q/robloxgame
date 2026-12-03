--!strict
-- Classes pick your aura STYLE; your essence picks its colour (essence tier) and size (auraPower).
-- Unlocked automatically by milestone, chosen in the Class menu. styleNotes are the art direction
-- for Effects/ClassAura, taken from the user's reference videos (see docs/PHASE8.md).
local Types = require(script.Parent.Parent.Types)

local function req(kind: Types.UnlockKind, amount: number, label: string): Types.UnlockRequirement
	return { kind = kind, amount = amount, label = label }
end

local list: { Types.ClassDef } = {
	{
		id = "wanderer",
		name = "Wanderer",
		order = 1,
		description = "+2 walk speed",
		requirement = req("free", 0, ""),
		bonus = { stat = "walkSpeed", kind = "add", perLevel = 2 },
		primary = Color3.fromRGB(235, 240, 255),
		secondary = Color3.fromRGB(150, 170, 255),
		styleNotes = "Soft starter aura: a few essence-coloured wisps orbiting the waist, a faint "
			.. "ground ring and rising motes. Calm, readable, never busy.",
	},
	{
		id = "demon",
		name = "Demon",
		order = 2,
		description = "x1.25 essence",
		requirement = req("ascensions", 3, "Unlocks after 3 Ascensions"),
		bonus = { stat = "essenceMult", kind = "mult", perLevel = 1.25 },
		primary = Color3.fromRGB(255, 30, 40),
		secondary = Color3.fromRGB(90, 0, 10),
		styleNotes = "Video 'Demon Aura VFX': a crimson vortex at the feet made of curved crescent "
			.. "slash streaks spiralling inward, rippling ground rings pulsing out, red flame wisps "
			.. "licking up the body, ember sparks flung outward, dark-red glow on the character.",
	},
	{
		id = "arcanist",
		name = "Arcanist",
		order = 3,
		description = "x1.5 rune luck",
		requirement = req("lifetimeEssence", 1e12, "Unlocks after collecting 1T Essence"),
		bonus = { stat = "runeLuck", kind = "mult", perLevel = 1.5 },
		primary = Color3.fromRGB(255, 120, 40),
		secondary = Color3.fromRGB(70, 90, 255),
		styleNotes = "Video 'Megumin Explosion': a blue rune circle on the ground and a vertical "
			.. "stack of 3-4 counter-rotating orange/red rune circles above the head, each smaller, "
			.. "a bright charging core spark, and every few seconds a short fire pillar + ring flash.",
	},
	{
		id = "celestial",
		name = "Celestial",
		order = 4,
		description = "x1.5 stardust",
		requirement = req("galaxyLevel", 10, "Unlocks at Galaxy Level 10"),
		bonus = { stat = "stardustMult", kind = "mult", perLevel = 1.5 },
		primary = Color3.fromRGB(170, 90, 255),
		secondary = Color3.fromRGB(80, 120, 255),
		styleNotes = "Video 'Celestial Rain': a swirling violet nebula cloud hovering above, a "
			.. "glowing orb with a white crescent ring orbiting it, a purple spiral sigil on the "
			.. "ground and small stars raining down around the player.",
	},
	{
		id = "prism",
		name = "Prism",
		order = 5,
		description = "x1.5 title luck",
		requirement = req("transcendences", 1, "Unlocks after your 1st Transcendence"),
		bonus = { stat = "titleLuck", kind = "mult", perLevel = 1.5 },
		primary = Color3.fromRGB(255, 255, 255),
		secondary = Color3.fromRGB(120, 220, 255),
		styleNotes = "Video 'Chromatic Opus': a white light pillar with chromatic red/cyan "
			.. "fringes, a bright white ground ring, white forked lightning crawling down from "
			.. "above, prismatic light streaks and a sharp flash every few seconds.",
	},
	{
		id = "solar",
		name = "Solar",
		order = 6,
		description = "x2 solar flux",
		requirement = req("treeNodes", 25, "Unlocks after owning 25 tree upgrades"),
		bonus = { stat = "solarMult", kind = "mult", perLevel = 2 },
		primary = Color3.fromRGB(255, 215, 110),
		secondary = Color3.fromRGB(255, 150, 40),
		styleNotes = "Golden reference image: a wide golden magic circle on the ground with "
			.. "compass/clock geometry, 3-4 broad translucent golden ribbons sweeping in big "
			.. "circles around the player, warm golden dust swirling at the core.",
	},
	{
		id = "abyssal",
		name = "Abyssal",
		order = 7,
		description = "x2 void matter",
		requirement = req("transcendences", 3, "Unlocks after 3 Transcendences"),
		bonus = { stat = "voidMult", kind = "mult", perLevel = 2 },
		primary = Color3.fromRGB(120, 40, 255),
		secondary = Color3.fromRGB(10, 0, 30),
		styleNotes = "Sol's-RNG style sheet: a small black-hole orb above the head with a purple "
			.. "accretion ring, purple lightning crackling over a dark sphere around the body, "
			.. "void rings rippling on the ground.",
	},
}

return table.freeze(list)
