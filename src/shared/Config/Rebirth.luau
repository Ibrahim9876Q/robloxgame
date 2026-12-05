--!strict
local Types = require(script.Parent.Parent.Types)

local resetCurrencies = table.freeze({ essence = true } :: { [Types.CurrencyId]: boolean })
local resetUpgradeBoards = table.freeze({ essence = true } :: { [Types.UpgradeBoardId]: boolean })
local keepCurrencies: { Types.CurrencyId } = {
	"shards",
	"energy",
	"runeDust",
	"aether",
	"stardust",
	"moonstone",
	"nebulaGas",
	"cometShards",
	"solarFlux",
	"voidMatter",
	"starlight",
	"quasarCores",
}
local keepUpgradeBoards: { Types.UpgradeBoardId } = { "ascension", "energy", "rune", "transcend" }

return table.freeze({
	baseRequirement = 1e6,
	requirementGrowth = 5,
	bonusPerRebirth = 1.5,
	requestInterval = 0.6,
	accent = Color3.fromRGB(116, 236, 182),
	reset = table.freeze({
		currencies = resetCurrencies,
		upgradeBoards = resetUpgradeBoards,
	}),
	keep = table.freeze({
		currencies = table.freeze(keepCurrencies),
		upgradeBoards = table.freeze(keepUpgradeBoards),
		profileFields = table.freeze({
			"schemaVersion",
			"essenceThisAscension",
			"essenceLifetime",
			"ascensions",
			"transcendences",
			"zones",
			"runes",
			"runesOpenedTotal",
			"titles",
			"equippedTitle",
			"titleRolls",
			"settings",
			"lastOnline",
			"playTime",
			"trees",
			"galaxy",
			"classId",
			"classes",
			"counters",
			"runeAltars",
			"bestTitleRank",
			"tokens",
			"tokenTick",
			"achievements",
			"pinnedCurrencies",
			"purchases",
			"robuxSpent",
			"offlineEssencePending",
		}),
	}),
})
