--!strict
local Shop = require(game:GetService("ReplicatedStorage").Shared.Config.Shop)
local Gui = require(script.Parent.Components.Gui)
local Cards = require(script.Parent.ShopCards)
local Chrome = require(script.Parent.ShopChrome)
local Featured = require(script.Parent.ShopFeatured)

type Layout = (width: number, compact: boolean) -> ()
type PassStyle = { tint: Color3, badge: string?, icon: string? }
local Catalog = {}
local titles: { [string]: string } = {
	Featured = "Game Passes",
	["Game Passes"] = "Game Passes",
	Boosts = "Token Boosts",
	["Progress Skips"] = "Ascension",
	Tokens = "Star Token Packs",
}
local passStyles: { [string]: PassStyle } = {
	doubleEssence = { tint = Color3.fromRGB(148, 90, 255), badge = "BEST VALUE" },
	doubleRuneLuck = { tint = Color3.fromRGB(33, 213, 146), badge = "POPULAR" },
	fastRunes = { tint = Color3.fromRGB(255, 168, 46) },
	autoCollect = { tint = Color3.fromRGB(47, 205, 246), icon = "magnet" },
	vip = { tint = Color3.fromRGB(243, 78, 168) },
	doubleStardust = { tint = Color3.fromRGB(84, 188, 255), badge = "NEW" },
	wideCollect = { tint = Color3.fromRGB(79, 222, 193), badge = "NEW" },
}

local function heading(parent: Instance, name: string, subtitle: string?): Frame
	local row = Gui.frame(parent, "SectionHeading", UDim2.new(1, 0, 0, 30))
	row.LayoutOrder = #parent:GetChildren()
	local text = Cards.label(
		row,
		string.upper(name),
		UDim2.fromScale(0.98, 1),
		UDim2.fromScale(0.006, 0),
		25,
		true,
		true
	)
	if subtitle then
		text.Size = UDim2.fromScale(0.31, 1)
		Cards.label(
			row,
			subtitle,
			UDim2.fromScale(0.63, 0.91),
			UDim2.fromScale(0.333, 0.05),
			15,
			false,
			true
		)
	end
	return row
end

local function grid(
	parent: ScrollingFrame,
	name: string,
	count: number,
	columns: number,
	layouts: { Layout }
): Frame
	local group = Gui.frame(parent, name, UDim2.fromScale(1, 0))
	group.LayoutOrder = #parent:GetChildren()
	local tiles = Gui.grid(group, columns, 290, 13)
	tiles.HorizontalAlignment = Enum.HorizontalAlignment.Left
	table.insert(layouts, function(width, compact)
		local cols = math.min(columns, if compact then (if width < 275 then 1 else 2) else columns)
		local gap = if compact then 10 else 14
		local usable = width - (cols - 1) * gap
		local cardWidth = math.max(1, math.floor(usable / cols))
		local height = math.clamp(math.round(cardWidth * 1.39), 178, 310)
		tiles.CellSize = UDim2.fromOffset(cardWidth, height)
		tiles.CellPadding = UDim2.fromOffset(gap, gap)
		tiles.FillDirectionMaxCells = cols
		local rows = math.ceil(count / cols)
		group.Size = UDim2.new(1, 0, 0, rows * height + (rows - 1) * gap)
	end)
	return group
end

function Catalog.new(
	content: Frame,
	bind: (string, Cards.Price, boolean?) -> (),
	checkout: (string, boolean?) -> (),
	details: (string) -> ()
)
	local layouts: { Layout } = {}
	local pages: { [string]: ScrollingFrame } = {}
	local passes: { [string]: Shop.Pass } = {}
	local offers: { [string]: Shop.Offer } = {}
	for _, pass in Shop.Passes do
		passes[pass.key] = pass
	end
	for _, offer in Shop.Offers do
		offers[offer.key] = offer
	end
	local function addPass(container: Frame, key: string)
		local pass = passes[key]
		local style: PassStyle = passStyles[key] or { tint = Color3.fromRGB(167, 118, 247) }
		bind(
			key,
			Cards.tile(
				container,
				{
					name = pass.name,
					description = pass.description,
					icon = style.icon or pass.icon,
					color = style.tint,
					badge = style.badge,
				},
				function()
					checkout(key)
				end,
				if pass.changesRuneOdds
					then function()
						details(key)
					end
					else nil
			)
		)
	end

	for name in titles do
		local scroll = Gui.scroll(content, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
		scroll.Name = name
		scroll.Visible = name == "Featured"
		scroll.ScrollBarThickness = 4
		scroll.ScrollBarImageColor3 = Cards.purple
		Gui.list(scroll, 10)
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 3)
		padding.PaddingBottom = UDim.new(0, 12)
		padding.Parent = scroll
		pages[name] = scroll
	end

	local featuredScroll = pages.Featured
	local promo = Gui.frame(featuredScroll, "FeaturedOffers", UDim2.new(1, 0, 0, 250))
	local skip, luck = offers.skipAscension, offers.luckSurge
	local featured = Featured.new(promo, function()
		checkout(Shop.Bundle.key, true)
	end, {
		name = skip.name,
		description = "Instantly complete your next Ascension.",
		icon = skip.icon,
		top = Color3.fromRGB(250, 80, 168),
		bottom = Color3.fromRGB(120, 41, 243),
		buy = function()
			checkout(skip.key)
		end,
	}, {
		name = luck.name .. " (15 min)",
		description = luck.description,
		icon = luck.icon,
		top = Color3.fromRGB(38, 207, 129),
		bottom = Color3.fromRGB(19, 118, 143),
		buy = function()
			checkout(luck.key)
		end,
		details = function()
			details(luck.key)
		end,
	})
	bind(Shop.Bundle.key, featured.bundle, true)
	bind(skip.key, featured.skip)
	bind(luck.key, featured.luck)
	table.insert(layouts, function(width, compact)
		promo.Size = UDim2.new(
			1,
			0,
			0,
			if compact
				then math.clamp(math.round(width * 1.06), 278, 420)
				else math.round(width * 0.222)
		)
		featured.fit(compact)
	end)
	local preview = { "doubleEssence", "doubleRuneLuck", "fastRunes", "autoCollect", "vip" }
	heading(featuredScroll, titles.Featured, "Permanent perks")
	local featuredGrid = grid(featuredScroll, "FeaturedPasses", #preview, 5, layouts)
	for _, key in preview do
		addPass(featuredGrid, key)
	end

	local allPasses = pages["Game Passes"]
	heading(allPasses, titles["Game Passes"], "Permanent perks")
	local passGrid = grid(allPasses, "AllPasses", #Shop.Passes, 5, layouts)
	for _, pass in Shop.Passes do
		addPass(passGrid, pass.key)
	end

	for _, section in { "progression", "boosts" } do
		local name: Chrome.Page = if section == "progression" then "Progress Skips" else "Boosts"
		local scroll = pages[name]
		local items = {}
		for _, offer in Shop.Offers do
			if offer.section == section then
				table.insert(items, offer)
			end
		end
		heading(scroll, titles[name])
		local tiles = grid(scroll, name, #items, 3, layouts)
		for _, offer in items do
			local tint = if offer.key == "luckSurge"
				then Color3.fromRGB(33, 213, 146)
				elseif offer.key == "skipAscension" then Color3.fromRGB(245, 82, 167)
				else Cards.purple
			bind(
				offer.key,
				Cards.tile(
					tiles,
					{
						name = offer.name,
						description = offer.description,
						icon = offer.icon,
						color = tint,
					},
					function()
						checkout(offer.key)
					end,
					if offer.changesRuneOdds
						then function()
							details(offer.key)
						end
						else nil
				)
			)
		end
	end

	local tokens = pages.Tokens
	heading(tokens, titles.Tokens, "Available in Robux")
	local packs = {}
	for _, product in Shop.Products do
		if product.tokens and product.key ~= Shop.Bundle.key then
			table.insert(packs, product)
		end
	end
	local packGrid = grid(tokens, "Packs", #packs, 5, layouts)
	for _, pack in packs do
		bind(
			pack.key,
			Cards.tile(packGrid, {
				name = pack.name,
				description = "",
				icon = "token",
				color = Color3.fromRGB(253, 184, 68),
			}, function()
				checkout(pack.key, true)
			end),
			true
		)
	end

	return pages,
		featured,
		function(width: number, compact: boolean)
			for _, layout in layouts do
				layout(width, compact)
			end
		end
end

return Catalog
