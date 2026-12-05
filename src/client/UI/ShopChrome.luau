--!strict
local Gui = require(script.Parent.Components.Gui)
local Cards = require(script.Parent.ShopCards)
local Art = require(script.Parent.ShopArt)

local Chrome = {}

export type Page = "Featured" | "Game Passes" | "Boosts" | "Progress Skips" | "Tokens"
export type Controls = {
	wallet: Frame,
	amount: TextLabel,
	setPage: (Page) -> (),
	setCurrency: (Cards.Currency) -> (),
	fit: (number, number) -> number,
}
local pages: { { key: Page, tint: Color3, width: number } } = {
	{ key = "Featured", tint = Color3.fromRGB(255, 180, 49), width = 132 },
	{ key = "Game Passes", tint = Color3.fromRGB(153, 105, 251), width = 159 },
	{ key = "Boosts", tint = Color3.fromRGB(41, 202, 228), width = 111 },
	{ key = "Progress Skips", tint = Color3.fromRGB(224, 77, 164), width = 184 },
	{ key = "Tokens", tint = Color3.fromRGB(234, 172, 67), width = 111 },
}

function Chrome.new(
	parent: Frame,
	close: () -> (),
	choosePage: (Page) -> (),
	chooseCurrency: (Cards.Currency) -> (),
	earnLine: string
): Controls
	local header = Gui.frame(parent, "Header", UDim2.fromScale(1, 0.108))
	Cards.round(header, 23)
	Cards.fill(header, Color3.fromRGB(255, 90, 179), Color3.fromRGB(189, 46, 118))
	local underline = Gui.frame(parent, "HeaderUnderline", UDim2.fromScale(1, 0))
	underline.BackgroundColor3, underline.BackgroundTransparency = Color3.fromRGB(248, 136, 199), 0
	local cart = Art.mark(header, "cart", UDim2.fromScale(0.05, 0.62))
	cart.AnchorPoint = Vector2.new(0, 0.5)
	local title = Cards.label(
		header,
		"SHOP",
		UDim2.fromScale(0.22, 0.75),
		UDim2.fromScale(0.07, 0.12),
		49,
		true,
		true
	)
	Gui.textStroke(title, 3, header)

	local switch = Gui.frame(header, "CurrencySwitch", UDim2.fromScale(0.235, 0.52))
	switch.BackgroundColor3, switch.BackgroundTransparency = Color3.fromRGB(103, 34, 70), 0.10
	Cards.round(switch, 25)
	Gui.stroke(switch, Color3.fromRGB(248, 154, 201), 2, 0.55)
	local segments: { [Cards.Currency]: { button: TextButton, text: TextLabel, glow: UIStroke } } =
		{}
	local function segment(currency: Cards.Currency, x: number)
		local button = Cards.button(
			switch,
			UDim2.fromScale(0.475, 0.82),
			UDim2.fromScale(x, 0.09),
			function()
				chooseCurrency(currency)
			end
		)
		button.Name = currency
		Cards.round(button, 24)
		button.BackgroundColor3 = Color3.fromRGB(255, 247, 251)
		local glow = Gui.stroke(button, Color3.fromRGB(255, 194, 230), 4, 0.5)
		local icon = Art.mark(
			button,
			if currency == "Robux" then "robux" else "token",
			UDim2.fromScale(0.16, 0.56),
			Color3.fromRGB(143, 27, 100)
		)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0.12, 0.5)
		local text = Cards.label(
			button,
			string.upper(currency),
			UDim2.fromScale(0.68, 0.96),
			UDim2.fromScale(0.28, 0.02),
			17,
			true,
			true
		)
		segments[currency] = { button = button, text = text, glow = glow }
	end
	segment("Robux", 0.023)
	segment("Tokens", 0.503)

	local wallet = Gui.frame(header, "Wallet", UDim2.fromScale(0.155, 0.59))
	wallet.BackgroundColor3, wallet.BackgroundTransparency = Color3.fromRGB(109, 30, 74), 0.07
	Cards.round(wallet, 14)
	local coin = Art.mark(wallet, "token", UDim2.fromScale(0.23, 0.54))
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.fromScale(0.085, 0.49)
	local amount = Cards.label(
		wallet,
		"0",
		UDim2.fromScale(0.65, 0.48),
		UDim2.fromScale(0.32, 0.10),
		26,
		true,
		true
	)
	amount.TextColor3 = Cards.gold
	Cards.label(
		wallet,
		earnLine,
		UDim2.fromScale(0.68, 0.36),
		UDim2.fromScale(0.32, 0.54),
		12,
		true,
		true
	)

	local exit =
		Cards.button(header, UDim2.fromScale(0.056, 0.66), UDim2.fromScale(0.968, 0.5), close)
	exit.Name = "Close"
	exit.AnchorPoint = Vector2.new(1, 0.5)
	Gui.square(exit)
	Cards.fill(exit, Color3.fromRGB(255, 89, 95), Color3.fromRGB(177, 28, 54))
	Gui.stroke(exit, Color3.fromRGB(255, 187, 162), 2)
	local x = Art.mark(exit, "close", UDim2.fromScale(0.55, 0.55))
	x.Position = UDim2.fromScale(0.225, 0.225)

	local nav = Gui.frame(parent, "ShopTabs", UDim2.fromScale(0.96, 0.05))
	local row = Gui.list(nav, 9, true)
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	local tabs: {
		[Page]: {
			button: TextButton,
			gradient: UIGradient,
			text: TextLabel,
			edge: UIStroke,
			glow: UIStroke,
		},
	} =
		{}
	for order, def in pages do
		local button = Cards.button(
			nav,
			UDim2.fromOffset(def.width, 42),
			UDim2.fromScale(0, 0),
			function()
				choosePage(def.key)
			end
		)
		button.Name, button.LayoutOrder = def.key, order
		local gradient = Cards.fill(button, Cards.white, Cards.white)
		local edge = Gui.stroke(button, def.tint, 2, 0.12)
		local glow = Gui.stroke(button, def.tint, 6, 0.75)
		local label = Cards.label(
			button,
			string.upper(def.key),
			UDim2.fromScale(0.92, 0.93),
			UDim2.fromScale(0.04, 0.035),
			17,
			true
		)
		tabs[def.key] =
			{ button = button, gradient = gradient, text = label, edge = edge, glow = glow }
	end

	return {
		wallet = wallet,
		amount = amount,
		setPage = function(selected: Page)
			for page, tab in tabs do
				local active = page == selected
				tab.gradient.Color = if active
					then ColorSequence.new(
						Color3.fromRGB(255, 248, 218),
						Color3.fromRGB(255, 184, 53)
					)
					else ColorSequence.new(
						Color3.fromRGB(37, 26, 70),
						Color3.fromRGB(19, 12, 42)
					)
				tab.text.TextColor3 = if active then Color3.fromRGB(64, 33, 13) else Cards.mute
				tab.glow.Enabled = active
			end
		end,
		setCurrency = function(selected: Cards.Currency)
			for currency, item in segments do
				local active = currency == selected
				item.button.BackgroundTransparency = if active then 0 else 1
				item.text.TextColor3 = if active
					then Color3.fromRGB(143, 27, 100)
					else Color3.fromRGB(255, 215, 239)
				item.glow.Enabled = active
			end
		end,
		fit = function(width: number, height: number): number
			local compact = width < 610
			local upper = math.clamp(math.round(height * 0.107), if compact then 42 else 50, 94)
			local switchHeight = if compact then 31 else math.round(upper * 0.55)
			local headerHeight = upper + (if compact then switchHeight + 4 else 0)
			local tabMargin = math.clamp(math.round(height * 0.023), 9, 21)
			local edge = math.clamp(math.round(width * 0.0225), 8, 28)
			local tabHeight = math.clamp(math.round(height * 0.049), 29, 42)
			header.Size = UDim2.new(1, 0, 0, headerHeight)
			underline.Size = UDim2.new(1, 0, 0, if compact then 3 else 5)
			underline.Position = UDim2.fromOffset(0, headerHeight - 1)
			cart.Size = UDim2.fromOffset(upper * 0.47, upper * 0.47)
			cart.Position = UDim2.fromOffset(edge, upper * 0.5)
			title.Size = UDim2.fromOffset(width * (if compact then 0.30 else 0.24), upper * 0.75)
			title.Position = UDim2.fromOffset(edge + upper * 0.54, upper * 0.10)
			switch.Position = UDim2.fromOffset(
				if compact then width * 0.20 else width * 0.465,
				if compact then upper else (upper - switchHeight) / 2
			)
			switch.Size = UDim2.fromOffset(width * (if compact then 0.60 else 0.23), switchHeight)
			wallet.Position =
				UDim2.fromOffset(width * (if compact then 0.51 else 0.732), upper * 0.19)
			wallet.Size = UDim2.fromOffset(width * (if compact then 0.31 else 0.135), upper * 0.60)
			exit.Size = UDim2.fromOffset(upper * 0.62, upper * 0.62)
			exit.Position = UDim2.new(1, -edge, 0, upper * 0.5)

			nav.Position = UDim2.fromOffset(edge, headerHeight + tabMargin)
			nav.Size = UDim2.new(1, -edge * 2, 0, tabHeight)
			row.Padding = UDim.new(0, if compact then 4 else 9)
			local factor = math.min(1, (width - edge * 2 - 36) / 697)
			for _, def in pages do
				tabs[def.key].button.Size =
					UDim2.fromOffset(math.max(36, math.floor(def.width * factor)), tabHeight)
			end
			return headerHeight + tabMargin * 2 + tabHeight
		end,
	}
end

return Chrome
