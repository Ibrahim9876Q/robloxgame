--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Net = require(Shared.Net)
local Shop = require(Shared.Config.Shop)
local Types = require(Shared.Types)
local purchaseBurst = require(Shared.Effects.ShopPurchaseBurst)
local Gui = require(script.Parent.Components.Gui)
local Counter = require(script.Parent.Components.Counter)
local Motion = require(script.Parent.Kit.Motion)
local Cards = require(script.Parent.ShopCards)
local Chrome = require(script.Parent.ShopChrome)
local Dialogs = require(script.Parent.ShopDialogs)
local Catalog = require(script.Parent.ShopCatalog)
local Budget = require(script.Parent.WorldGuiBudget)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Shake = require(script.Parent.Parent.Controllers.ScreenShakeController)

type Paint = { key: string, robuxOnly: boolean?, draw: Cards.Price }
type Tab = {
	scroll: ScrollingFrame,
	featured: Catalog.FeaturedControls?,
	fit: (number, boolean) -> (),
	paints: { Paint },
}
local ShopView = {}
local player = Players.LocalPlayer
local closeActive: (() -> ())? = nil
local currency: Cards.Currency = "Robux"
local TAB_SLIDE = TweenInfo.new(0.19, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local passes: { [string]: Shop.Pass } = {}
local products: { [string]: Shop.Product } = {}
local offers: { [string]: Shop.Offer } = {}
for _, pass in Shop.Passes do
	passes[pass.key] = pass
end
for _, product in Shop.Products do
	products[product.key] = product
end
for _, offer in Shop.Offers do
	offers[offer.key] = offer
end
local bundleValue = products.tokens500.price
for _, key in Shop.Bundle.perks do
	bundleValue += passes[key].price
end

local function stars(parent: Frame)
	local random = Random.new(15)
	for index = 1, 43 do
		local dot = Gui.frame(
			parent,
			"Star",
			UDim2.fromOffset(if index % 8 == 0 then 2 else 1, 1),
			UDim2.fromScale(random:NextNumber(0.025, 0.975), random:NextNumber(0.15, 0.975))
		)
		dot.BackgroundColor3 = Color3.fromRGB(229, 201, 255)
		dot.BackgroundTransparency = random:NextNumber(0.38, 0.83)
	end
end

local function mount(parent: Frame, close: () -> ())
	local scope = Scope.new(parent)
	local latest: Types.ClientState? = nil
	local page: Chrome.Page? = nil
	local tabs: { [Chrome.Page]: Tab } = {}
	local activeTab: Tab? = nil
	local chrome: Chrome.Controls
	local transition: Tween? = nil
	local content = Gui.frame(parent, "CatalogViewport", UDim2.fromScale(1, 1))
	content.ClipsDescendants = true

	local function viewPrice(paint: Paint)
		local key = paint.key
		local pass, product, offer = passes[key], products[key], offers[key]
		local state = latest
		local mode: Cards.Currency = if paint.robuxOnly then "Robux" else currency
		local endsAt = Shop.Bundle.endsAt
		local bundle = key == Shop.Bundle.key
		local claimed = bundle and state and state.data.counters[Shop.Bundle.claimCounter] == 1
		local owned = pass and player:GetAttribute("ShopPass_" .. key) == true
		local restricted = ((offer and offer.changesRuneOdds) or (pass and pass.changesRuneOdds))
			and player:GetAttribute(Shop.RUNE_ODDS_POLICY_ATTRIBUTE) ~= true
		local waiting = mode == "Tokens"
			and pass
			and pass.id
			and player:GetAttribute("ShopPassReady_" .. key) ~= true
		local amount = if pass then pass.price elseif offer then offer.cost else product.price
		if claimed or owned then
			paint.draw(mode, "Owned", false, false)
		elseif bundle and endsAt and os.time() >= endsAt then
			paint.draw(mode, "Ended", false, false)
		elseif restricted or waiting then
			local denied = player:GetAttribute(Shop.RUNE_ODDS_POLICY_ATTRIBUTE) == false
			paint.draw(
				mode,
				if denied and restricted then "Unavailable" else "Loading",
				false,
				false
			)
		else
			paint.draw(mode, Cards.amount(amount), state ~= nil)
		end
	end

	local function paintPrices()
		if activeTab then
			for _, paint in activeTab.paints do
				viewPrice(paint)
			end
		end
	end

	local function checkout(key: string, robuxOnly: boolean?)
		local pass = passes[key]
		if not robuxOnly and currency == "Tokens" then
			local offer = offers[key]
			if
				offer
				and offer.reward.kind == "ascend"
				and latest
				and latest.data.tokens >= offer.cost
			then
				Dialogs.confirmSkip(parent, offer.cost, function()
					Net.event("TokenPurchase"):FireServer(key)
				end)
			else
				Net.event("TokenPurchase"):FireServer(key)
			end
		else
			if pass and pass.id then
				Shake.expectPass(key)
			end
			Net.event("ShopPurchase"):FireServer(key)
		end
	end

	local function details(key: string)
		local state = latest
		if not state then
			return
		end
		local factor: number
		if key == "luckSurge" then
			local expiry = player:GetAttribute(Shop.LuckSurge.untilAttribute)
			factor = if typeof(expiry) == "number" and expiry > os.time()
				then 1
				else Shop.LuckSurge.multiplier
		else
			local perk = passes[key].perk
			factor = if perk and player:GetAttribute("ShopPass_" .. key) ~= true
				then perk.amount
				else 1
		end
		Dialogs.odds(parent, state, factor, key == "luckSurge")
	end

	local function animateFeatured(active: boolean)
		local featured = activeTab and activeTab.featured
		if featured then
			featured.animate(active)
		end
	end

	local function updateBundle()
		local featured = activeTab and activeTab.featured
		if not featured then
			return
		end
		local endsAt = Shop.Bundle.endsAt
		local claimed = latest and latest.data.counters[Shop.Bundle.claimCounter] == 1
		local alreadyHasPerk = false
		for _, key in Shop.Bundle.perks do
			if player:GetAttribute("ShopPass_" .. key) == true then
				alreadyHasPerk = true
				break
			end
		end
		featured.separatePrice(
			if not claimed
					and not alreadyHasPerk
					and (not endsAt or os.time() < endsAt)
				then Cards.amount(bundleValue) .. " Robux separately"
				else ""
		)
		if claimed then
			featured.status("CLAIMED")
		elseif endsAt then
			local remaining = math.max(0, endsAt - os.time())
			featured.status(
				if remaining <= 0
					then "OFFER ENDED"
					else string.format(
						"ENDS IN %02d:%02d:%02d",
						remaining // 3600,
						remaining // 60 % 60,
						remaining % 60
					)
			)
		else
			featured.status(if currency == "Tokens" then "ROBUX ONLY" else "ONE PER PLAYER")
		end
	end
	local function setCurrency(nextCurrency: Cards.Currency)
		currency = nextCurrency
		chrome.setCurrency(currency)
		paintPrices()
		updateBundle()
	end

	local function fit()
		local size = parent.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local top = chrome.fit(size.X, size.Y)
		local inset = math.clamp(math.round(size.X * 0.0225), 8, 28)
		content.Position = UDim2.fromOffset(inset, top)
		content.Size = UDim2.new(1, -inset * 2, 1, -top - inset)
		if activeTab then
			activeTab.fit(math.max(1, math.floor(size.X - inset * 2 - 5)), size.X < 610)
		end
	end

	local function setPage(nextPage: Chrome.Page)
		if nextPage == page then
			return
		end
		if transition then
			transition:Cancel()
			transition = nil
		end
		local previous = activeTab
		if previous then
			animateFeatured(false)
			previous.scroll.Parent = nil
		end
		local tab = tabs[nextPage]
		if not tab then
			local paints: { Paint } = {}
			local scroll, featured, fitTab = Catalog.build(
				content,
				nextPage,
				function(key, draw, robuxOnly)
					table.insert(paints, { key = key, draw = draw, robuxOnly = robuxOnly })
				end,
				checkout,
				details
			)
			tab = { scroll = scroll, featured = featured, fit = fitTab, paints = paints }
			tabs[nextPage] = tab
		end
		page, activeTab = nextPage, tab
		local slide = previous ~= nil and not Theme.reduced()
		tab.scroll.Position = UDim2.fromOffset(if slide then 11 else 0, 0)
		tab.scroll.Parent = content
		chrome.setPage(nextPage)
		fit()
		paintPrices()
		updateBundle()
		animateFeatured(latest ~= nil and not Theme.reduced())
		if slide then
			transition = Theme.tween(tab.scroll, TAB_SLIDE, { Position = UDim2.fromOffset(0, 0) })
		end
		if previous then
			local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
			if playerGui then
				Budget.fit(playerGui, player)
			end
		end
	end

	chrome = Chrome.new(
		parent,
		close,
		setPage,
		setCurrency,
		string.format("+1 every %dm %02ds", Shop.TOKEN_INTERVAL // 60, Shop.TOKEN_INTERVAL % 60)
	)
	chrome.setCurrency(currency)
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	setPage("Featured")

	local setBalance = Counter.bind(chrome.amount, BigNum.zero(), function(value)
		return Cards.amount(math.round(BigNum.toNumber(value)))
	end)
	local shine = Motion.sweep(chrome.wallet)
	local function burst()
		if not Theme.reduced() then
			shine()
			purchaseBurst(chrome.wallet)
		end
	end
	local spent = player:GetAttribute("RobuxSpent")
	scope.add(player:GetAttributeChangedSignal("RobuxSpent"):Connect(function()
		local nextSpent = player:GetAttribute("RobuxSpent")
		if typeof(nextSpent) == "number" and typeof(spent) == "number" and nextSpent > spent then
			burst()
		end
		spent = nextSpent
	end))
	for key in passes do
		scope.add(player:GetAttributeChangedSignal("ShopPass_" .. key):Connect(function()
			paintPrices()
			updateBundle()
		end))
		scope.add(player:GetAttributeChangedSignal("ShopPassReady_" .. key):Connect(paintPrices))
	end
	scope.add(
		player:GetAttributeChangedSignal(Shop.RUNE_ODDS_POLICY_ATTRIBUTE):Connect(paintPrices)
	)
	if Shop.Bundle.endsAt then
		local clock = task.spawn(function()
			while true do
				task.wait(1)
				updateBundle()
				paintPrices()
			end
		end)
		scope.onDestroy(function()
			task.cancel(clock)
		end)
	end
	scope.onDestroy(function()
		if transition then
			transition:Cancel()
		end
		for _, tab in tabs do
			if tab ~= activeTab then
				tab.scroll:Destroy()
			end
		end
	end)
	scope.state(function(state)
		local before = latest
		latest = state
		setBalance(
			BigNum.new(state.data.tokens),
			before == nil or state.data.settings.reducedEffects
		)
		animateFeatured(not state.data.settings.reducedEffects)
		if before and state.data.tokens < before.data.tokens then
			burst()
		end
		paintPrices()
		updateBundle()
	end)
end

function ShopView.open(parent: Instance)
	ShopView.close()
	local root =
		Gui.frame(parent, "Shop", UDim2.fromScale(0.625, 0.785), UDim2.fromScale(0.5, 0.49))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	local zoom = Gui.scale(root)
	local body = Gui.frame(root, "CosmicShop", UDim2.fromScale(1, 1))
	body.Active = true
	Cards.round(body, 24)
	Cards.fill(body, Color3.fromRGB(43, 20, 96), Color3.fromRGB(10, 6, 32), 94)
	Gui.stroke(body, Color3.fromRGB(157, 123, 255), 3)
	Gui.stroke(body, Color3.fromRGB(149, 110, 255), 10, 0.81)
	stars(body)

	local scope = Scope.new(root)
	local motion: Tween? = nil
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		if motion then
			motion:Cancel()
		end
		if Theme.reduced() then
			root:Destroy()
			return
		end
		local exit = Theme.tween(
			zoom,
			TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = 0.94 }
		)
		motion = exit
		scope.add(exit.Completed:Once(function()
			root:Destroy()
		end))
	end
	scope.onDestroy(function()
		if closeActive == close then
			closeActive = nil
		end
		if motion then
			motion:Cancel()
		end
	end)
	closeActive = close
	if parent:IsA("GuiObject") then
		local function fit()
			local size = parent.AbsoluteSize
			local height = math.min(850, math.floor(size.Y * 0.82))
			local width = if size.X < size.Y
				then math.floor(size.X * 0.95)
				else math.min(math.floor(size.X * 0.94), math.floor(height * 1200 / 850))
			root.Size = UDim2.fromOffset(width, height)
		end
		scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
		fit()
	end
	mount(body, close)
	if not Theme.reduced() then
		zoom.Scale = 0.94
		motion = Theme.tween(
			zoom,
			TweenInfo.new(0.23, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
	end
end

function ShopView.close()
	if closeActive then
		closeActive()
	end
end

return ShopView
