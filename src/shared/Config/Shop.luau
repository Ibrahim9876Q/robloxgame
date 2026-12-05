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
	description: string,
	perk: PassPerk?,
	changesRuneOdds: boolean?,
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
	description: string,
	section: "progression" | "boosts",
	reward: { kind: "surge", surge: Surge }
		| { kind: "essence", seconds: number }
		| { kind: "ascend" },
	changesRuneOdds: boolean?,
}

local essencePass: Pass = {
	key = "doubleEssence",
	name = "2x Essence",
	price = 199,
	id = 2110991553,
	icon = "essence",
	description = "Double the value of Essence pickups.",
	perk = { stat = "essenceMult", amount = 2 },
}
local passes: { Pass } = {
	essencePass,
	{
		key = "doubleRuneLuck",
		name = "2x Rune Luck",
		price = 249,
		id = 2110717552,
		icon = "runes",
		description = "Permanently double your Rune Luck stat.",
		perk = { stat = "runeLuck", amount = 2 },
		changesRuneOdds = true,
	},
	{
		key = "fastRunes",
		name = "Fast Runes",
		price = 199,
		id = 2109906444,
		icon = "energy",
		description = "Open runes twice as fast, up to the speed cap.",
		perk = { stat = "runeSpeed", amount = 2 },
	},
	{
		key = "autoCollect",
		name = "Auto Collect",
		price = 149,
		id = 2107759515,
		icon = "stardust",
		description = "Automatically collect nearby Essence.",
	},
	{
		key = "runeClone",
		name = "+1 Rune Clone",
		price = 349,
		id = 2108365487,
		icon = "runes",
		description = "Double the rune rolls in each opening.",
	},
	{
		key = "vip",
		name = "VIP",
		price = 399,
		id = 2109498618,
		icon = "titles",
		description = "Unlock the VIP title and chat tag.",
	},
	{
		key = "extraTitleSlot",
		name = "Extra Title Slot",
		price = 249,
		id = 2107591684,
		icon = "titles",
		description = "Equip one more title at a time.",
	},
	{
		key = "doubleStardust",
		name = "2x Stardust",
		price = 199,
		id = 2109066705,
		icon = "stardust",
		description = "Double the Stardust you earn.",
		perk = { stat = "stardustMult", amount = 2 },
	},
	{
		key = "wideCollect",
		name = "Wide Collect",
		price = 129,
		id = 2111101516,
		icon = "collectRange",
		description = "Increase your Essence pickup range by 50%.",
		perk = { stat = "collectRange", amount = 1.5 },
	},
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
	paidSecondsCounter = "shopPaidEssenceSeconds",
}
local offers: { Offer } = {
	{
		key = "skipAscension",
		name = "Skip Ascension",
		cost = 99,
		icon = "upgrades",
		description = "Gain one Ascension now. The normal Ascension reset applies.",
		section = "progression",
		reward = { kind = "ascend" },
	},
	{
		key = "luckSurge",
		name = "Luck Surge",
		cost = 49,
		icon = "runes",
		description = "Double your Rune Luck stat for 15 minutes.",
		section = "progression",
		reward = { kind = "surge", surge = luck },
		changesRuneOdds = true,
	},
	{
		key = "essenceSurge",
		name = "Essence Surge",
		cost = 35,
		icon = "essence",
		description = "Double the value of Essence pickups for 15 minutes.",
		section = "boosts",
		reward = { kind = "surge", surge = essence },
	},
	{
		key = "instantEssence",
		name = "1h of Essence",
		cost = 75,
		icon = "essence",
		description = "Get an hour of estimated Essence income instantly.",
		section = "boosts",
		reward = { kind = "essence", seconds = 3600 },
	},
	{
		key = "essenceCache",
		name = "4h of Essence",
		cost = 229,
		icon = "essence",
		description = "Get four hours of estimated Essence income instantly.",
		section = "boosts",
		reward = { kind = "essence", seconds = 4 * 3600 },
	},
}

-- Set the Creator Dashboard's base prices to these values. Keep regional
-- pricing and price optimization off on dual-currency products for 1:1 pricing.
local products: { Product } = {
	{ key = "tokens100", name = "+100 Tokens", price = 100, id = 3739853627, tokens = 100 },
	{ key = "tokens500", name = "+500 Tokens", price = 500, id = 3739853751, tokens = 500 },
	{ key = "tokens2500", name = "+2,500 Tokens", price = 2500, id = 3739853898, tokens = 2500 },
	{
		key = "tokens10000",
		name = "+10,000 Tokens",
		price = 10000,
		id = 3739854030,
		tokens = 10000,
	},
	{
		key = "tokens50000",
		name = "+50,000 Tokens",
		price = 50000,
		id = 3739854129,
		tokens = 50000,
	},
}
local productIds: { [string]: number? } = {
	skipAscension = 3739854241,
	luckSurge = 3739854330,
	essenceSurge = 3739854427,
	instantEssence = 3739854540,
	essenceCache = 3739854636,
}
for _, offer in offers do
	table.insert(products, {
		key = offer.key,
		name = offer.name,
		price = offer.cost,
		id = productIds[offer.key],
	})
end

local bundle = {
	key = "cosmicStarter",
	name = "Cosmic Starter Bundle",
	price = 399,
	id = 3739854698 :: number?,
	tokens = 500,
	perks = { "doubleEssence", "autoCollect" },
	claimCounter = "shopCosmicStarterClaimed",
	endsAt = nil :: number?,
}
table.insert(products, bundle)

local function perkCounter(key: string): string
	return "shopPerk_" .. key
end

local function savedPerks(counters: { [string]: number }): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	for _, pass in passes do
		if counters[perkCounter(pass.key)] == 1 then
			owned[pass.key] = true
		end
	end
	return owned
end

-- Set text and a Unix expiry to announce a server-wide event. An optional Unix
-- start time schedules the announcement. The banner hook publishes display text.
local SERVER_EVENT: ServerEvent? = nil

return {
	Products = products,
	Passes = passes,
	Bundle = bundle,
	perkCounter = perkCounter,
	savedPerks = savedPerks,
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
	PASS_PROMPT_TIMEOUT = 120,
	POLICY_RETRY_INTERVAL = 15,
	RUNE_ODDS_POLICY_ATTRIBUTE = "ShopRuneOddsPurchasesAllowed",
	RECEIPT_HISTORY_LIMIT = 200,
	AUTO_COLLECT_INTERVAL = 2,
	EXTRA_RUNE_CLONES = 1,
	BASE_TITLE_SLOTS = 1,
	EXTRA_TITLE_SLOTS = 1,
	VIP_TITLE = "VIP",
	VIP_CHAT_TAG = "[VIP]",
}
