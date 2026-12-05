--!strict
-- Phase 9: five rune altars. Each has its own rune pool (Config.Runes, field `altar`) and its own
-- milestones (Config.RuneMilestones). The Starter altar is free from the first second of play.
local Types = require(script.Parent.Parent.Types)

local function req(kind: Types.UnlockKind, amount: number, label: string): Types.UnlockRequirement
	return { kind = kind, amount = amount, label = label }
end

local list: { Types.RuneAltarDef } = {
	{
		id = "starter",
		name = "Starter Rune",
		order = 1,
		zone = "rune_sanctum",
		requirement = req("free", 0, ""),
		color = Color3.fromRGB(120, 220, 255),
		secondary = Color3.fromRGB(40, 90, 200),
		description = "Free from the start. Stand in the circle to open runes.",
	},
	{
		id = "advanced",
		name = "Advanced Rune",
		order = 2,
		zone = "rune_sanctum",
		requirement = req("ascensions", 1, "Unlocks after your 1st Ascension"),
		color = Color3.fromRGB(255, 80, 70),
		secondary = Color3.fromRGB(120, 10, 20),
		description = "Stronger runes with energy and shard boosts.",
	},
	{
		id = "prime",
		name = "Prime Rune",
		order = 3,
		zone = "twilight_field",
		requirement = req("ascensions", 5, "Unlocks after 5 Ascensions"),
		color = Color3.fromRGB(90, 255, 120),
		secondary = Color3.fromRGB(10, 110, 40),
		description = "Rune luck and rarity boosts; feeds the galaxy.",
	},
	{
		id = "ancient",
		name = "Ancient Rune",
		order = 4,
		zone = "astral_field",
		requirement = req("transcendences", 1, "Unlocks after your 1st Transcendence"),
		color = Color3.fromRGB(255, 200, 80),
		secondary = Color3.fromRGB(140, 70, 0),
		description = "Huge essence and aether multipliers.",
	},
	{
		id = "celestial",
		name = "Celestial Rune",
		order = 5,
		zone = "constellation_peak",
		requirement = req("transcendences", 3, "Unlocks after 3 Transcendences"),
		color = Color3.fromRGB(200, 120, 255),
		secondary = Color3.fromRGB(60, 20, 140),
		description = "The rarest runes in the cosmos.",
	},
}

return table.freeze(list)
