--!strict
local Types = require(script.Parent.Parent.Types)

export type AchievementId =
	"essenceCollected"
	| "runesOpened"
	| "ascensions"
	| "titlesRolled"
	| "starsCollected"
export type Definition = {
	id: AchievementId,
	name: string,
	goal: string,
	icon: string,
	base: number,
	growth: number,
	stat: Types.StatId,
	bonusPerLevel: number,
}

local definitions: { Definition } = {
	{
		id = "essenceCollected",
		name = "Essence Collected",
		goal = "Collect %s Essence",
		icon = "essence",
		base = 500,
		growth = 1.7,
		stat = "runeBulk",
		bonusPerLevel = 0.045,
	},
	{
		id = "runesOpened",
		name = "Runes Opened",
		goal = "Open %s Runes",
		icon = "runes",
		base = 100,
		growth = 1.029,
		stat = "essenceMult",
		bonusPerLevel = 0.035,
	},
	{
		id = "ascensions",
		name = "Ascensions",
		goal = "Complete %s Ascensions",
		icon = "shards",
		base = 1,
		growth = 1.029,
		stat = "shardMult",
		bonusPerLevel = 0.035,
	},
	{
		id = "titlesRolled",
		name = "Titles Rolled",
		goal = "Roll %s Titles",
		icon = "titles",
		base = 10,
		growth = 1.029,
		stat = "titleLuck",
		bonusPerLevel = 0.025,
	},
	{
		id = "starsCollected",
		name = "Stars Collected",
		goal = "Collect %s Stars",
		icon = "stardust",
		base = 25,
		growth = 1.029,
		stat = "stardustMult",
		bonusPerLevel = 0.035,
	},
}

return {
	Definitions = definitions,
	MAX_LEVEL = 999,
}
