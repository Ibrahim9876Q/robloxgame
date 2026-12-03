--!strict
local Types = require(script.Parent.Parent.Types)

export type Product = {
	key: string,
	name: string,
	price: number,
	id: number?,
	tokens: number?,
}

export type PassPerk = { stat: Types.StatId, amount: number }
export type Pass = {
	key: string,
	name: string,
	price: number,
	id: number?,
	icon: string,
	perk: PassPerk?,
}

export type Surge = {
	counter: string,
	untilAttribute: string,
	multiplierAttribute: string,
	duration: number,
	multiplier: number,
	stat: Types.StatId,
	bannerStat: string,
	paidSecondsCounter: string?,
}

export type ServerEvent = {
	text: string,
	startsAt: number?,
	endsAt: number,
}

export type Offer = {
	key: string,
	name: string,
	cost: number,
	icon: string,
	surge: Surge?,
	essenceSeconds: number?,
}

-- Create these Developer Products and Passes on the Creator Dashboard, then paste
-- their IDs here and update the placeholder display prices to match the Dashboard.
local products: { Product } = {
	{ key = "tokens100", name = "+100 Tokens", price = 100, id = nil, tokens = 100 },
	{ key = "tokens500", name = "+500 Tokens", price = 500, id = nil, tokens = 500 },
	{ key = "tokens2500", name = "+2,500 Tokens", price = 2500, id = nil, tokens = 2500 },
	{ key = "tokens10000", name = "+10,000 Tokens", price = 10000, id = nil, tokens = 10000 },
	{ key = "tokens50000", name = "+50,000 Tokens", price = 50000, id = nil, tokens = 50000 },
	{ key = "skipAscension", name = "Skip Ascension", price = 99, id = nil },
	{ key = "luckSurge", name = "Luck Surge (15 min)", price = 49, id = nil },
}

local essencePass: Pass = {
	key = "doubleEssence",
	name = "2x Essence",
	price = 199,
	id = nil,
	icon = "essence",
	perk = { stat = "essenceMult", amount = 2 },
}
local passes: { Pass } = {
	essencePass,
	{
		key = "doubleRuneLuck",
		name = "2x Rune Luck",
		price = 249,
		id = nil,
		icon = "runes",
		perk = { stat = "runeLuck", amount = 2 },
	},
	{
		key = "fastRunes",
		name = "Fast Runes",
		price = 199,
		id = nil,
		icon = "energy",
		perk = { stat = "runeSpeed", amount = 2 },
	},
	{ key = "autoCollect", name = "Auto Collect", price = 149, id = nil, icon = "stardust" },
	{ key = "runeClone", name = "+1 Rune Clone", price = 349, id = nil, icon = "runes" },
	{ key = "vip", name = "VIP", price = 399, id = nil, icon = "titles" },
	{ key = "extraTitleSlot", name = "Extra Title Slot", price = 249, id = nil, icon = "titles" },
}

local luck: Surge = {
	counter = "shopLuckSurgeUntil",
	untilAttribute = "ComboLuckSurgeUntil",
	multiplierAttribute = "ComboLuckSurgeMultiplier",
	duration = 15 * 60,
	multiplier = 2,
	stat = "runeLuck",
	bannerStat = "Rune Luck",
	paidSecondsCounter = "shopPaidLuckSeconds",
}
local essence: Surge = {
	counter = "shopEssenceSurgeUntil",
	untilAttribute = "ComboEssenceSurgeUntil",
	multiplierAttribute = "ComboEssenceSurgeMultiplier",
	duration = 15 * 60,
	multiplier = 2,
	stat = "essenceMult",
	bannerStat = "Essence",
}
local offers: { Offer } = {
	{ key = "luckSurge", name = "Luck Surge (15 min)", cost = 35, icon = "runes", surge = luck },
	{
		key = "essenceSurge",
		name = "Essence Surge (15 min)",
		cost = 35,
		icon = "essence",
		surge = essence,
	},
	{
		key = "instantEssence",
		name = "Instant 1h of Essence",
		cost = 75,
		icon = "essence",
		essenceSeconds = 3600,
	},
}

local SKIP_ASCENSION_KEEP_UPGRADES = table.freeze({ ess_spawn = true, ess_bulk = true })
-- Set text and a Unix expiry to announce a server-wide event. An optional Unix
-- start time schedules the announcement. The banner hook publishes display text.
local SERVER_EVENT: ServerEvent? = nil

return {
	Products = products,
	Passes = passes,
	EssencePass = essencePass,
	Offers = offers,
	Surges = { luck, essence },
	LuckSurge = luck,
	SERVER_EVENT = SERVER_EVENT,
	TOKEN_INTERVAL = 8 * 60,
	TOKEN_PLAYTIME_COUNTER = "shopTokenPlayTime",
	PROMPT_INTERVAL = 2,
	TOKEN_PURCHASE_INTERVAL = 0.5,
	PIN_INTERVAL = 0.15,
	PASS_REFRESH_INTERVAL = 5 * 60,
	PASS_RETRY_INTERVAL = 10,
	RECEIPT_HISTORY_LIMIT = 200,
	AUTO_COLLECT_INTERVAL = 2,
	EXTRA_RUNE_CLONES = 1,
	BASE_TITLE_SLOTS = 1,
	EXTRA_TITLE_SLOTS = 1,
	VIP_TITLE = "VIP",
	VIP_CHAT_TAG = "[VIP]",
	SKIP_ASCENSION_KEEP_UPGRADES = SKIP_ASCENSION_KEEP_UPGRADES,
}
