--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local ProfileSchema = require(Shared.ProfileSchema)
local Shop = require(Shared.Config.Shop)
local Stats = require(Shared.Stats)
local Types = require(Shared.Types)
local DataService = require(script.Parent.DataService)
local ShopEligibility = require(script.Parent.ShopEligibility)
local ShopPasses = require(script.Parent.ShopPasses)
local StateService = require(script.Parent.StateService)
local ESSENCE: Types.CurrencyId = "essence"

type Receipt = { PlayerId: number, ProductId: number, PurchaseId: string, CurrencySpent: number }
type Action = "prompt" | "spend" | "pin"
type NoticeKind = "info" | "error" | "success"
local ShopService = {}
local products: { [string]: Shop.Product } = {}
local productsById: { [number]: Shop.Product } = {}
local passes: { [string]: Shop.Pass } = {}
local offers: { [string]: Shop.Offer } = {}
local currencies: { [string]: boolean } = {}
local lastUse: { [Player]: { [Action]: number } } = {}
local connections: { RBXScriptConnection } = {}
local stopped = false
local cadence: { [Action]: number } = {
	prompt = Shop.PROMPT_INTERVAL,
	spend = Shop.TOKEN_PURCHASE_INTERVAL,
	pin = Shop.PIN_INTERVAL,
}

for _, product in Shop.Products do
	products[product.key] = product
	if product.id then
		productsById[product.id] = product
	end
end
for _, pass in Shop.Passes do
	passes[pass.key] = pass
end
for _, offer in Shop.Offers do
	offers[offer.key] = offer
end
for _, currency in Config.Currencies do
	currencies[currency.id] = true
end

local function notify(player: Player, message: string, kind: NoticeKind)
	Net.event("Notify"):FireClient(player, { text = message, kind = kind })
end

local function allow(player: Player, action: Action): boolean
	if stopped or player.Parent ~= Players then
		return false
	end
	local times = lastUse[player]
	if not times then
		times = {}
		lastUse[player] = times
	end
	local now = os.clock()
	if now - (times[action] or -math.huge) < cadence[action] then
		return false
	end
	times[action] = now
	return true
end

local function mirrorBanner(player: Player, now: number, text: string?, endsAt: number?)
	local event = Shop.SERVER_EVENT
	if event and event.text ~= "" and now >= (event.startsAt or 0) and now < event.endsAt then
		text = if text then event.text .. " · " .. text else event.text
		endsAt = math.min(event.endsAt, endsAt or event.endsAt)
	end
	if player:GetAttribute("EventEndsAt") ~= endsAt then
		player:SetAttribute("EventEndsAt", endsAt)
	end
	if player:GetAttribute("EventBannerText") ~= text then
		player:SetAttribute("EventBannerText", text)
	end
end

local function mirrorSurges(player: Player, data: Types.PlayerData, now: number): boolean
	local changed = false
	local banner: string? = nil
	local nextExpiry: number? = nil
	for _, surge in Shop.Surges do
		local expiry = Stats.surgeExpiry(data, surge, now)
		local untilAt = if expiry > now then expiry else nil
		if untilAt then
			local description = `x{surge.multiplier} {surge.bannerStat}`
			banner = if banner then banner .. " & " .. description else description
			nextExpiry = math.min(nextExpiry or untilAt, untilAt)
		end
		if player:GetAttribute(surge.untilAttribute) ~= untilAt then
			player:SetAttribute(
				surge.multiplierAttribute,
				if untilAt then surge.multiplier else nil
			)
			player:SetAttribute(surge.untilAttribute, untilAt)
			changed = true
		end
	end
	mirrorBanner(player, now, if banner then banner .. " surge active" else nil, nextExpiry)
	return changed
end

type AscensionResult = { ascensions: number, tier: number, multiplier: number }

local function grantOffer(
	data: Types.PlayerData,
	offer: Shop.Offer,
	now: number,
	paid: boolean
): (Types.BigNum?, AscensionResult?)
	local reward = offer.reward
	if reward.kind == "surge" then
		local surge = reward.surge
		local paidCounter = surge.paidSecondsCounter
		if paid and paidCounter then
			data.counters[paidCounter] = (data.counters[paidCounter] or 0) + surge.duration
		else
			data.counters[surge.counter] = math.max(data.counters[surge.counter] or 0, now)
				+ surge.duration
		end
	elseif reward.kind == "ascend" then
		return nil, Formulas.applyAscension(data, Stats.compute(data, now))
	else
		local essence = Formulas.shopEssence(data, Stats.compute(data, now), reward.seconds)
		data.currencies[ESSENCE] = BigNum.add(data.currencies[ESSENCE], essence)
		data.essenceThisAscension = BigNum.add(data.essenceThisAscension, essence)
		data.essenceLifetime = BigNum.add(data.essenceLifetime, essence)
		return essence, nil
	end
	return nil, nil
end

local function publishAscension(player: Player, ascension: AscensionResult?)
	if ascension then
		StateService.progressReset:Fire(player, "ascend")
		Net.event("Ascended"):FireClient(player, ascension)
	end
end

local function processReceipt(receipt: Receipt): Enum.ProductPurchaseDecision
	local pending = Enum.ProductPurchaseDecision.NotProcessedYet
	if stopped then
		return pending
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and StateService.get(player)
	if not player or not data then
		return pending
	end
	local id = receipt.PurchaseId
	if data.purchases[id] == nil then
		local product = productsById[receipt.ProductId]
		if not product or id == "" or not ProfileSchema.isWhole(receipt.CurrencySpent) then
			return pending
		end
		local tokens = product.tokens
		local offer = offers[product.key]
		local now = os.time()
		if not tokens and not offer then
			return pending
		end
		local ascension: AscensionResult? = nil
		StateService.mutate(player, function(profile)
			if tokens then
				profile.tokens += tokens
			elseif offer then
				local _, result = grantOffer(profile, offer, now, true)
				ascension = result
			end
			if product.key == Shop.Bundle.key then
				for _, key in Shop.Bundle.perks do
					profile.counters[Shop.perkCounter(key)] = 1
				end
				profile.counters[Shop.Bundle.claimCounter] = 1
			end
			profile.purchases[id] = now
			profile.robuxSpent += receipt.CurrencySpent
		end)
		if data.purchases[id] == nil then
			return pending
		end
		if product.key == Shop.Bundle.key then
			ShopPasses.sync(player)
		end
		publishAscension(player, ascension)
		mirrorSurges(player, data, now)
	end
	if DataService.saveReceipt(player, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return pending
end

local function prompt(player: Player, key: unknown, ...: unknown)
	if not allow(player, "prompt") or type(key) ~= "string" or select("#", ...) ~= 0 then
		return
	end
	local product, pass = products[key], passes[key]
	local data = StateService.get(player)
	if (not product and not pass) or not data then
		return
	end
	local offer = offers[key]
	if
		((offer and offer.changesRuneOdds) or (pass and pass.changesRuneOdds))
		and not ShopEligibility.allowsRuneOdds(player)
	then
		notify(player, "Rune Luck purchases are unavailable.", "info")
		return
	end
	local id = if product then product.id elseif pass then pass.id else nil
	if not id then
		notify(player, "Coming soon", "info")
		return
	end
	if key == Shop.Bundle.key then
		local endsAt = Shop.Bundle.endsAt
		if data.counters[Shop.Bundle.claimCounter] == 1 or (endsAt and os.time() >= endsAt) then
			notify(player, "This bundle is unavailable.", "info")
			return
		end
	end
	if pass and ShopPasses.owns(player, pass.key) then
		notify(player, "You already own this pass.", "info")
		return
	end
	if pass and not ShopPasses.beginPrompt(player, pass) then
		return
	end
	local ok = pcall(function()
		if product then
			MarketplaceService:PromptProductPurchase(player, id)
		else
			MarketplaceService:PromptGamePassPurchase(player, id)
		end
	end)
	if not ok then
		if pass then
			ShopPasses.cancelPrompt(player, pass)
		end
		if player.Parent == Players then
			notify(player, "Could not open the purchase prompt. Try again.", "error")
		end
	end
end

local function spend(player: Player, key: unknown, ...: unknown)
	if not allow(player, "spend") or type(key) ~= "string" or select("#", ...) ~= 0 then
		return
	end
	local offer, pass, data = offers[key], passes[key], StateService.get(player)
	local cost = if offer then offer.cost elseif pass then pass.price else nil
	if not cost or not data then
		return
	end
	if
		((offer and offer.changesRuneOdds) or (pass and pass.changesRuneOdds))
		and not ShopEligibility.allowsRuneOdds(player)
	then
		notify(player, "Rune Luck purchases are unavailable.", "info")
		return
	end
	if pass then
		if not ShopPasses.ready(player, pass) then
			notify(player, "Still checking your pass ownership. Try again shortly.", "info")
			return
		end
		if ShopPasses.owns(player, key) then
			notify(player, "You already own this perk.", "info")
			return
		end
	end
	if data.tokens < cost then
		notify(player, "You need more Star Tokens.", "error")
		return
	end
	local now = os.time()
	local essence: Types.BigNum? = nil
	local ascension: AscensionResult? = nil
	local purchased = false
	StateService.mutate(player, function(profile)
		profile.tokens -= cost
		if offer then
			essence, ascension = grantOffer(profile, offer, now, false)
		elseif pass then
			profile.counters[Shop.perkCounter(key)] = 1
		end
		purchased = true
	end)
	if not purchased then
		return
	end
	if pass then
		ShopPasses.sync(player)
		notify(player, pass.name .. " unlocked.", "success")
		return
	end
	publishAscension(player, ascension)
	mirrorSurges(player, data, now)
	if offer and not ascension then
		notify(
			player,
			if essence
				then "+" .. BigNum.format(essence) .. " Essence"
				else offer.name .. " activated.",
			"success"
		)
	end
end

local function pinCurrency(player: Player, id: unknown, pinned: unknown, ...: unknown)
	if
		not allow(player, "pin")
		or type(id) ~= "string"
		or type(pinned) ~= "boolean"
		or select("#", ...) ~= 0
		or not currencies[id]
	then
		return
	end
	local data = StateService.get(player)
	if data and data.pinnedCurrencies[id] ~= pinned then
		StateService.mutate(player, function(profile)
			profile.pinnedCurrencies[id] = pinned
		end)
	end
end

local function tickTokensAndSurges(player: Player, data: Types.PlayerData, now: number)
	local key = Shop.TOKEN_PLAYTIME_COUNTER
	local paidThrough = data.counters[key] or data.playTime
	local earned = math.floor((data.playTime - paidThrough) / Shop.TOKEN_INTERVAL)
	local expired = mirrorSurges(player, data, now)
	if earned > 0 or expired then
		StateService.mutate(player, function(profile)
			if earned > 0 then
				profile.tokens += earned
				profile.tokenTick = now
				profile.counters[key] = paidThrough + earned * Shop.TOKEN_INTERVAL
			end
		end)
	end
end

function ShopService.init()
	Net.setupServer()
	MarketplaceService.ProcessReceipt = processReceipt
	table.insert(connections, Net.event("ShopPurchase").OnServerEvent:Connect(prompt))
	table.insert(connections, Net.event("TokenPurchase").OnServerEvent:Connect(spend))
	table.insert(connections, Net.event("PinCurrency").OnServerEvent:Connect(pinCurrency))
	table.insert(
		connections,
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(ShopPasses.purchaseFinished)
	)
	local loaded = StateService.loaded:Connect(function(player)
		local data = StateService.get(player)
		if data then
			ShopPasses.attach(player)
			ShopEligibility.attach(player)
			tickTokensAndSurges(player, data, os.time())
		end
	end)
	local leaving = StateService.removing:Connect(function(player)
		ShopPasses.remove(player)
		ShopEligibility.remove(player)
		lastUse[player] = nil
	end)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			lastUse[player] = nil
		end)
	)
	game:BindToClose(function()
		stopped = true
		loaded:Disconnect()
		leaving:Disconnect()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
end

function ShopService.start()
	while not stopped do
		task.wait(1)
		local clock = os.clock()
		ShopPasses.tick(clock)
		ShopEligibility.tick(clock)
		local now = os.time()
		for _, player in Players:GetPlayers() do
			local data = StateService.get(player)
			if data then
				tickTokensAndSurges(player, data, now)
			else
				mirrorBanner(player, now, nil, nil)
			end
		end
	end
end

return ShopService
