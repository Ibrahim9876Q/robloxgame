--!strict
-- Local luck, bulk, and speed bonuses affect rolls at the altar that earned them.
-- Other stats reward those milestones even while away from the altar.
local Types = require(script.Parent.Parent.Types)

local list: { Types.RuneMilestoneDef } = {}
local function boost(
	altar: Types.RuneAltarId,
	opened: number,
	stat: Types.StatId,
	kind: "mult" | "add",
	amount: number,
	label: string
)
	table.insert(
		list,
		{ altar = altar, opened = opened, stat = stat, kind = kind, amount = amount, label = label }
	)
end

local function reveal(altar: Types.RuneAltarId, opened: number, id: string)
	table.insert(list, {
		altar = altar,
		opened = opened,
		kind = "unlockRune",
		amount = 0,
		runeId = id,
		label = "Reveal a hidden rune",
	})
end

boost("starter", 50, "runeLuck", "mult", 1.15, "x1.15 Rune Luck")
boost("starter", 200, "runeBulk", "add", 1, "+1 Rune Bulk")
boost("starter", 650, "runeBulk", "mult", 1.25, "x1.25 Rune Bulk")
reveal("starter", 1500, "first_light")
boost("starter", 5000, "runeSpeed", "mult", 1.2, "x1.2 Rune Speed")
boost("starter", 18000, "essenceMult", "mult", 1.5, "x1.5 Essence")

boost("advanced", 150, "runeLuck", "mult", 1.15, "x1.15 Rune Luck")
boost("advanced", 650, "runeBulk", "add", 2, "+2 Rune Bulk")
boost("advanced", 2500, "runeBulk", "mult", 1.25, "x1.25 Rune Bulk")
reveal("advanced", 6500, "corona_break")
boost("advanced", 22000, "energyMult", "mult", 1.5, "x1.5 Energy")
boost("advanced", 75000, "shardMult", "mult", 1.5, "x1.5 Rebirth Points")

boost("prime", 450, "runeLuck", "mult", 1.15, "x1.15 Rune Luck")
boost("prime", 2000, "runeBulk", "add", 3, "+3 Rune Bulk")
boost("prime", 8000, "runeBulk", "mult", 1.25, "x1.25 Rune Bulk")
reveal("prime", 18000, "binary_crown")
boost("prime", 65000, "stardustMult", "mult", 1.5, "x1.5 Stardust")
boost("prime", 200000, "titleLuck", "mult", 1.5, "x1.5 Title Luck")

boost("ancient", 1200, "runeLuck", "mult", 1.15, "x1.15 Rune Luck")
boost("ancient", 6500, "runeBulk", "add", 5, "+5 Rune Bulk")
boost("ancient", 24000, "runeBulk", "mult", 1.25, "x1.25 Rune Bulk")
reveal("ancient", 55000, "before_stars")
boost("ancient", 200000, "essenceMult", "mult", 2, "x2 Essence")
boost("ancient", 650000, "aetherMult", "mult", 1.75, "x1.75 Aether")

boost("celestial", 4000, "runeLuck", "mult", 1.15, "x1.15 Rune Luck")
boost("celestial", 18000, "runeBulk", "add", 8, "+8 Rune Bulk")
boost("celestial", 65000, "runeBulk", "mult", 1.25, "x1.25 Rune Bulk")
reveal("celestial", 160000, "eventide")
boost("celestial", 550000, "starlightMult", "mult", 2, "x2 Starlight")
boost("celestial", 1750000, "essenceMult", "mult", 3, "x3 Essence")

return table.freeze(list)
