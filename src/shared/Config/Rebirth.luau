--!strict
local Types = require(script.Parent.Parent.Types)

local resetCurrencies = table.freeze({ essence = true } :: { [Types.CurrencyId]: boolean })
local resetUpgradeBoards = table.freeze({ essence = true } :: { [Types.UpgradeBoardId]: boolean })
local keptSpawnUpgrades =
	table.freeze({ ess_spawn = true, ess_bulk = true } :: { [string]: boolean })
type ResetFields = { essenceThisAscension: boolean?, rebirths: boolean?, ascensions: boolean? }
local keepCurrencies = table.freeze({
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
} :: { Types.CurrencyId })
local keepUpgradeBoards =
	table.freeze({ "ascension", "energy", "rune", "transcend" } :: { Types.UpgradeBoardId })
local ascensionKeepBoards =
	table.freeze({ "energy", "rune", "transcend" } :: { Types.UpgradeBoardId })
local keepProfileFields = table.freeze({
	"schemaVersion",
	"essenceLifetime",
	"ascensions",
	"transcendences",
	"rebirthsLifetime",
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
	"ascensionTree",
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
})
local keepRebirthFields = table.clone(keepProfileFields)
table.insert(keepRebirthFields, "essenceThisAscension")
local keepTranscendenceFields = table.clone(keepProfileFields)
table.remove(keepTranscendenceFields, table.find(keepTranscendenceFields, "ascensions"))
local keepTranscendenceCurrencies = table.clone(keepCurrencies)
table.remove(keepTranscendenceCurrencies, table.find(keepTranscendenceCurrencies, "energy"))
local keepTranscendenceBoards = table.clone(keepUpgradeBoards)
table.remove(keepTranscendenceBoards, table.find(keepTranscendenceBoards, "energy"))

return table.freeze({
	baseRequirement = 2.2e7,
	introCount = 20,
	quadraticCost = 30_000,
	lateCostStart = 250,
	lateCostBase = 1e12,
	lateCostGrowth = 1.045,
	pointsPerRebirth = 1,
	legacyActiveRebirthPoints = 1,
	maxCount = 2 ^ 53 - 1,
	requestInterval = 0.6,
	accent = Color3.fromRGB(116, 236, 182),
	reset = table.freeze({
		currencies = resetCurrencies,
		upgradeBoards = resetUpgradeBoards,
		profileFields = table.freeze({} :: ResetFields),
	}),
	keep = table.freeze({
		currencies = keepCurrencies,
		upgradeBoards = keepUpgradeBoards,
		profileFields = table.freeze(keepRebirthFields),
	}),
	ascension = table.freeze({
		bonusPerAscension = 0.45,
		bonusExponent = 0.65,
		keepSpawnUpgrades = keptSpawnUpgrades,
		reset = table.freeze({
			currencies = resetCurrencies,
			upgradeBoards = table.freeze(
				{ essence = true, ascension = true } :: { [Types.UpgradeBoardId]: boolean }
			),
			profileFields = table.freeze(
				{ essenceThisAscension = true, rebirths = true } :: ResetFields
			),
		}),
		keep = table.freeze({
			currencies = keepCurrencies,
			upgradeBoards = ascensionKeepBoards,
			profileFields = keepProfileFields,
		}),
	}),
	transcendence = table.freeze({
		reset = table.freeze({
			currencies = table.freeze(
				{ essence = true, energy = true } :: { [Types.CurrencyId]: boolean }
			),
			upgradeBoards = table.freeze(
				{ essence = true, energy = true } :: { [Types.UpgradeBoardId]: boolean }
			),
			profileFields = table.freeze({
				essenceThisAscension = true,
				rebirths = true,
				ascensions = true,
			} :: ResetFields),
		}),
		keep = table.freeze({
			currencies = table.freeze(keepTranscendenceCurrencies),
			upgradeBoards = table.freeze(keepTranscendenceBoards),
			profileFields = table.freeze(keepTranscendenceFields),
		}),
	}),
})
