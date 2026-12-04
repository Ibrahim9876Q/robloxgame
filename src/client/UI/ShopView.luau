--!strict
-- Refs 04–05 and capture-03, measured at 1920×1080 equivalent:
-- window ~936×586, header ~850×64, close ~62 square, body ~930×493.
-- Body RGB (12, 4, 6), rim RGB (93, 47, 57), 2 px stroke and 3 px radius.
-- Header magenta samples top (251, 149, 199), middle (199, 44, 78), bottom
-- (143, 26, 34). Kit supplies the diagonal stripes, sparkle, and opening tween.
-- Info strip ~635×33 green (11, 11, 0)→(39, 60, 27), balance ~256×61,
-- orange "+" ~38×38, 1–2 px borders, 28 px balance, 14 px earning line.
-- Three ~289×244 cards, 16 px gaps, ~16 px body inset. Olive fill stops at
-- 0 (22, 15, 0), .46 (40, 30, 3), 1 (103, 77, 3). Row two is rose.
-- Card rim 2 px, corners 3 px; coin ~111 px with a ~14 px glossy ring,
-- dark center and star. Gold ring stops at 0 (255, 223, 39), .48 (245, 150, 0),
-- 1 (241, 57, 7). Labels ~25 px italic and outlined in black at 2–3 px.
-- Buy button ~184×44, with green highlights sampled (145, 209, 135)
-- and shadows (36, 123, 26). Kit supplies the gloss, motion, and Robux glyph.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Shop = require(Shared.Config.Shop)
local Types = require(Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Cards = require(script.Parent.ShopCards)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

type Render = (Types.ClientState) -> ()
type OfferPaint = { button: GuiButton, cost: number }

local ShopView = {}
local WINDOW_SIZE = UDim2.fromScale(936 / 1920, 586 / 1080)
local HEADER = Color3.fromRGB(224, 56, 117)
local closeActive: (() -> ())? = nil

local ASPECT = 936 / 586
local EDGE = 16 / 930
local GAP = 16 / 930
local CARD_HEIGHT = 244 / 930
local PANEL = Color3.fromRGB(12, 4, 6)
local PANEL_RIM = Color3.fromRGB(93, 47, 57)
local COUNT_MOTION = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function groupDigits(value: number): string
	local digits = string.format("%.0f", value)
	local reverse = string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(reverse), "^,", ""))
end

local function buyRobux(
	card: Frame,
	key: string,
	price: number,
	id: number?,
	isPass: boolean,
	scope: Scope.Scope
)
	local player = Players.LocalPlayer
	local ownershipAttribute = "ShopPass_" .. key
	local priceText = groupDigits(price)
	local button = Kit.buyButton(card, {
		price = priceText,
		robux = true,
		onClick = function()
			Net.event("ShopPurchase"):FireServer(key)
		end,
	})
	local label: TextLabel? = nil
	for _, child in button:GetDescendants() do
		if child:IsA("TextLabel") and child.Text:sub(-#priceText) == priceText then
			label = child
			break
		end
	end
	local originalText = if label then label.Text else priceText
	local icon = button:FindFirstChild("Icon_robux", true)
	local function draw()
		local owned = isPass and player:GetAttribute(ownershipAttribute) == true
		button.Active = not owned
		button.Selectable = not owned
		if label then
			label.Text = if owned then "OWNED" else originalText
			label.TextColor3 = if id and not owned
				then Color3.new(1, 1, 1)
				else Color3.fromRGB(174, 177, 170)
		end
		if icon and icon:IsA("GuiObject") then
			icon.Visible = not owned
		end
	end
	draw()
	if isPass then
		scope.add(player:GetAttributeChangedSignal(ownershipAttribute):Connect(draw))
	end
end

local function section(
	scroll: ScrollingFrame,
	heading: string,
	onLayout: { (number, number) -> number },
	count: number
): (Frame, Frame)
	local group = Gui.frame(scroll, heading, UDim2.fromScale(1, 0))
	local title = Kit.text(group, heading, {
		size = UDim2.fromScale(1, 0),
		position = UDim2.fromScale(0, 0),
		stroke = 2.3,
		textSize = 24,
	})
	local grid =
		Gui.frame(group, "Cards", UDim2.fromScale(1 - 2 * EDGE, 1), UDim2.fromScale(EDGE, 0))
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.FillDirectionMaxCells = 3
	layout.Parent = grid
	local rows = math.ceil(count / 3)
	table.insert(onLayout, function(top, width)
		local titleHeight = math.round(width * 37 / 930)
		local cardHeight = math.round(width * CARD_HEIGHT)
		local gapHeight = math.round(width * GAP)
		local gridHeight = rows * cardHeight + (rows - 1) * gapHeight
		local columnGap = GAP / (1 - 2 * EDGE)
		layout.CellSize = UDim2.new((1 - 2 * columnGap) / 3, -1, 0, cardHeight)
		layout.CellPadding = UDim2.new(columnGap, 0, 0, gapHeight)
		group.Size = UDim2.new(1, 0, 0, titleHeight + gridHeight)
		group.Position = UDim2.fromOffset(0, top)
		title.Size = UDim2.new(1, 0, 0, titleHeight)
		grid.Position = UDim2.new(EDGE, 0, 0, titleHeight)
		grid.Size = UDim2.new(1 - 2 * EDGE, 0, 0, gridHeight)
		return titleHeight + gridHeight + gapHeight
	end)
	return grid, group
end

function ShopView.new(parent: Frame): Render
	local scope = Scope.new(parent)
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 0.89), UDim2.fromScale(0, 0.107))
	scroll.Name = "Catalog"
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 0
	local onLayout: { (number, number) -> number } = {}
	local productGrid = section(scroll, "TOKENS", onLayout, #Shop.Products)
	local offerGrid, offerSection = section(scroll, "TOKEN BOOSTS", onLayout, #Shop.Offers)
	local passGrid = section(scroll, "GAMEPASSES", onLayout, #Shop.Passes)

	local tokenIndex = 0
	for order, product in Shop.Products do
		if product.tokens then
			tokenIndex += 1
			local rose = tokenIndex > 3
			local ring = if rose then Cards.roseRing else Cards.goldRing
			local card = Cards.tile(productGrid, order, product.name, rose)
			local ornaments = (tokenIndex - 1) % 3
			if ornaments == 2 then
				Cards.coin(card, 0.28, 0.39, 0.26, ring, true)
			end
			if ornaments >= 1 then
				Cards.coin(card, 0.72, 0.39, 0.26, ring, true)
			end
			Cards.coin(card, 0.5, 0.29, 0.455, ring, false)
			buyRobux(card, product.key, product.price, product.id, false, scope)
		else
			local card = Cards.tile(productGrid, order, product.name, true)
			Cards.art(card, if product.key == "skipAscension" then "shards" else "runes")
			buyRobux(card, product.key, product.price, product.id, false, scope)
		end
	end
	for order, pass in Shop.Passes do
		local card = Cards.tile(passGrid, order, pass.name, order > 3)
		Cards.art(card, pass.icon)
		buyRobux(card, pass.key, pass.price, pass.id, true, scope)
	end
	local offerPaint: { OfferPaint } = {}
	for order, offer in Shop.Offers do
		local card = Cards.tile(offerGrid, order, offer.name, false)
		Cards.art(card, offer.icon)
		local button = Kit.buyButton(card, {
			price = tostring(offer.cost) .. " ✪",
			robux = false,
			onClick = function()
				Net.event("TokenPurchase"):FireServer(offer.key)
			end,
		})
		table.insert(offerPaint, { button = button, cost = offer.cost })
	end

	local function jump(y: number)
		scroll.CanvasPosition = Vector2.new(0, y)
	end
	local strip = Kit.panel(parent, {
		size = UDim2.fromScale(0.95, 0.068),
		position = UDim2.fromScale(0.02, 0.021),
		fill = Color3.new(1, 1, 1),
		border = Color3.fromRGB(81, 111, 59),
	})
	Cards.gradient(
		strip,
		Color3.fromRGB(17, 29, 14),
		Color3.fromRGB(30, 46, 21),
		Color3.fromRGB(48, 75, 33)
	)
	local info = Kit.text(strip, "Earn Star Tokens as you play.", {
		size = UDim2.fromScale(0.47, 0.88),
		position = UDim2.fromScale(0.017, 0.055),
		align = Enum.TextXAlignment.Left,
		textSize = 15,
		stroke = 1.5,
	})
	info.FontFace = Kit.font("Bold")
	info.TextWrapped = false
	info.TextScaled = true
	info.TextTruncate = Enum.TextTruncate.AtEnd
	local jumpToOffers = Kit.buyButton(strip, {
		price = "TOKEN BOOSTS",
		robux = false,
		onClick = function()
			jump(offerSection.Position.Y.Offset)
		end,
	})
	jumpToOffers.Size = UDim2.fromScale(0.185, 0.84)
	jumpToOffers.Position = UDim2.fromScale(0.61, 0.92)
	local balance = Kit.panel(parent, {
		size = UDim2.fromScale(0.279, 0.127),
		position = UDim2.fromScale(0.702, 0.018),
		fill = PANEL,
		border = PANEL_RIM,
	})
	balance.BackgroundTransparency = 0
	local add = Kit.tab(balance, {
		label = "+",
		color = Color3.fromRGB(250, 146, 18),
		onClick = function()
			jump(0)
		end,
	})
	add.Size = UDim2.fromScale(0.16, 0.63)
	add.Position = UDim2.fromScale(0.035, 0.125)
	Gui.square(add)
	Cards.coin(balance, 0.895, 0.47, 0.43, Cards.goldRing, false)
	local amount = Kit.text(balance, "0", {
		size = UDim2.fromScale(0.57, 0.50),
		position = UDim2.fromScale(0.22, 0.23),
		align = Enum.TextXAlignment.Right,
		colors = Cards.gold,
		stroke = 2.2,
		textSize = 28,
	})
	local earnLine =
		string.format("+1 EVERY %dM%dS", Shop.TOKEN_INTERVAL // 60, Shop.TOKEN_INTERVAL % 60)
	local earn = Kit.text(balance, earnLine, {
		size = UDim2.fromScale(0.85, 0.29),
		position = UDim2.fromScale(0.135, 0.81),
		align = Enum.TextXAlignment.Right,
		stroke = 1.5,
		textSize = 14,
	})
	earn.FontFace = Kit.font("Bold")

	local function resize()
		local top = 0
		for _, arrange in onLayout do
			top += arrange(top, scroll.AbsoluteSize.X)
		end
		scroll.CanvasSize = UDim2.fromOffset(0, top)
	end
	scope.add(scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()

	local count = Instance.new("NumberValue")
	count.Parent = amount
	local motion: Tween? = nil
	local displayed: number? = nil
	scope.add(count.Changed:Connect(function(value)
		amount.Text = groupDigits(math.round(value))
	end))
	scope.onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)
	return function(state)
		local tokens = state.data.tokens
		if tokens == displayed then
			return
		end
		if motion then
			motion:Cancel()
		end
		if displayed == nil or Theme.reduced() then
			count.Value = tokens
		else
			local countUp = TweenService:Create(count, COUNT_MOTION, { Value = tokens })
			motion = countUp
			countUp:Play()
		end
		displayed = tokens
		for _, paint in offerPaint do
			local label = paint.button:FindFirstChildOfClass("TextLabel")
			if label then
				label.TextColor3 = if tokens >= paint.cost
					then Color3.new(1, 1, 1)
					else Color3.fromRGB(183, 185, 176)
			end
		end
	end
end

function ShopView.open(parent: Instance)
	ShopView.close()
	local window =
		Kit.window("Shop", { title = "Shop", icon = "shop", color = HEADER, size = WINDOW_SIZE })
	Gui.aspect(window.root, ASPECT)
	window.body.BackgroundColor3 = PANEL
	window.root.Parent = parent
	local scope = Scope.new(window.root)
	if parent:IsA("GuiObject") then
		local function resize()
			local size = parent.AbsoluteSize
			window.root.Size = if size.X < size.Y
				then UDim2.fromScale(0.94, 0.55)
				elseif size.Y < 600 then UDim2.fromScale(0.80, 0.71)
				else WINDOW_SIZE
		end
		scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
		resize()
	end
	scope.add(window.onClosed:Connect(function()
		window.root:Destroy()
	end))
	scope.onDestroy(function()
		if closeActive == window.close then
			closeActive = nil
		end
	end)
	closeActive = window.close
	scope.state(ShopView.new(window.body))
	window.open()
end

function ShopView.close()
	if closeActive then
		closeActive()
	end
end

return ShopView
