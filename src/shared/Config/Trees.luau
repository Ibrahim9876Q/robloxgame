--!strict
-- Upgrade trees laid out physically on each island's tree plaza (Workspace.World.Trees/<treeId>).
-- Agent 1 owns the balance and fills every tree (12-20 nodes each); the galaxy tree is the
-- "second tier": its nodes cost Essence AND Stardust and give the biggest essence boosts.
-- Rules: grid (0,0) = plaza centre, rows grow away from the entrance (+Y), columns -3..3.
-- A node is buyable once ANY of `requires` has level >= 1. Every entry of `costs` is paid together.
local Types = require(script.Parent.Parent.Types)

local function cost(currency: Types.CurrencyId, base: number, growth: number): Types.TreeCost
	return { currency = currency, base = base, growth = growth }
end

local list: { Types.TreeNodeDef } = {
	-- ===== galaxy (Starfall Isle) =====
	{
		id = "gal_core",
		tree = "galaxy",
		name = "Stellar Core",
		description = "x1.5 essence per level",
		grid = Vector2.new(0, 0),
		requires = {},
		costs = { cost("essence", 2e9, 4), cost("stardust", 25, 2.2) },
		maxLevel = 10,
		effect = { stat = "essenceMult", kind = "mult", perLevel = 1.5 },
	},
	{
		id = "gal_starfall",
		tree = "galaxy",
		name = "Starfall",
		description = "Stars fall 12% faster",
		grid = Vector2.new(-1, 1),
		requires = { "gal_core" },
		costs = { cost("stardust", 40, 1.9) },
		maxLevel = 15,
		effect = { stat = "starSpawnSpeed", kind = "mult", perLevel = 1.12 },
	},
	{
		id = "gal_dust",
		tree = "galaxy",
		name = "Dense Dust",
		description = "x1.3 stardust per star",
		grid = Vector2.new(1, 1),
		requires = { "gal_core" },
		costs = { cost("essence", 8e9, 3.5), cost("stardust", 60, 2) },
		maxLevel = 20,
		effect = { stat = "stardustMult", kind = "mult", perLevel = 1.3 },
	},
}

return table.freeze(list)
