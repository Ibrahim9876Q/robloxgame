--!strict
-- Bonuses for total runes opened (all runes combined).
local Types = require(script.Parent.Parent.Types)

local list: { Types.RuneMilestoneDef } = {
	{
		totalOpened = 1e3,
		stat = "runeLuck",
		kind = "mult",
		amount = 1.15,
		label = "x1.15 Rune Luck",
	},
	{ totalOpened = 1e4, stat = "runeBulk", kind = "add", amount = 2, label = "+2 Rune Bulk" },
	{
		totalOpened = 1e5,
		stat = "runeLuck",
		kind = "mult",
		amount = 1.25,
		label = "x1.25 Rune Luck",
	},
	{ totalOpened = 1e6, stat = "runeBulk", kind = "add", amount = 5, label = "+5 Rune Bulk" },
	{ totalOpened = 1e7, stat = "runeLuck", kind = "mult", amount = 1.5, label = "x1.5 Rune Luck" },
	{ totalOpened = 1e8, stat = "essenceMult", kind = "mult", amount = 10, label = "x10 Essence" },
}

return table.freeze(list)
