--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Types = require(Shared.Types)

local Button = require(script.Parent.Components.Button)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

local Details = {}
type View = {
	id: string,
	name: string,
	description: string,
	effect: string,
	cost: string,
	balance: Types.BigNum,
	color: Color3,
	status: string,
	canBuy: boolean,
	owned: boolean,
	reduced: boolean,
}
local scale = UDim2.fromScale
local rgb = Color3.fromRGB
local CLICK = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local currencies: { [Types.CurrencyId]: Types.CurrencyDef } = {}
for _, currency in Config.Currencies do
	currencies[currency.id] = currency
end

function Details.currencyName(id: Types.CurrencyId): string
	return currencies[id].name
end

function Details.currencyColor(id: Types.CurrencyId): Color3
	return Kit.colors[id] or currencies[id].color
end

function Details.mount(parent: Frame, purchase: () -> boolean): (View) -> ()
	local card = Kit.panel(parent, {
		size = scale(1, 1),
		position = scale(0, 0),
		border = Kit.colors.tree,
		fill = rgb(20, 13, 31),
	})
	card.Name = "AscensionNodeDetails"
	card.Active = false
	local stroke = card:FindFirstChildOfClass("UIStroke")
	local scope = Scope.new(card)
	local function line(text: string, y: number, height: number, maxSize: number): TextLabel
		return Kit.text(card, text, {
			size = scale(0.90, height),
			position = scale(0.05, y),
			textSize = maxSize,
			align = Enum.TextXAlignment.Left,
		})
	end

	local name = line("", 0.031, 0.13, 28)
	local description = line("", 0.177, 0.15, 17)
	description.TextWrapped = true
	description.TextScaled = true
	description.FontFace = Kit.font("Bold")
	local effect = line("", 0.354, 0.13, 22)
	Kit.divider(
		card,
		{ width = UDim.new(0.90, 0), position = scale(0.5, 0.505), color = Kit.colors.tree }
	)
	local cost = line("", 0.53, 0.11, 20)
	local wallet = line("Balance", 0.654, 0.10, 16)
	wallet.Size = scale(0.27, 0.10)
	local balance = Kit.text(card, "", {
		size = scale(0.61, 0.10),
		position = scale(0.34, 0.654),
		textSize = 16,
		align = Enum.TextXAlignment.Left,
	})
	local showBalance = Counter.bind(balance, BigNum.zero())
	local status = line("", 0.798, 0.147, 17)
	status.Size = scale(0.57, 0.147)
	status.TextWrapped = true
	status.TextScaled = true

	local buy = Instance.new("TextButton")
	buy.Name = "Buy"
	buy.Text = ""
	buy.AutoButtonColor = false
	buy.Size = scale(0.32, 0.17)
	buy.Position = scale(0.79, 0.87)
	buy.AnchorPoint = Vector2.new(0.5, 0.5)
	buy.Parent = card
	Gui.corner(buy, 7)
	local rim = Gui.stroke(buy, rgb(186, 153, 223), 1)
	local caption = Kit.text(buy, "Buy", {
		size = scale(0.84, 0.83),
		position = scale(0.08, 0.085),
		textSize = 23,
	})
	local pop = Gui.scale(buy)
	local motion: Tween? = nil
	scope.onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)
	scope.add(buy.Activated:Connect(function()
		if not purchase() then
			return
		end
		Button.playClick()
		if motion then
			motion:Cancel()
		end
		if not Theme.reduced() then
			pop.Scale = 1.12
			motion = Theme.tween(pop, CLICK, { Scale = 1 })
		end
	end))

	local lastNode: string? = nil
	return function(view)
		if stroke then
			stroke.Color = view.color
		end
		name.Text = view.name
		description.Text = view.description
		effect.Text = view.effect
		effect.TextColor3 = Theme.readable(view.color)
		cost.Text = view.cost
		showBalance(view.balance, lastNode ~= view.id or view.reduced)
		lastNode = view.id
		status.Text = view.status
		caption.Text = if view.owned then "Owned" else "Buy"
		buy.Active = view.canBuy
		buy.Interactable = view.canBuy
		buy.Selectable = view.canBuy
		buy.AutoButtonColor = view.canBuy
		buy.BackgroundColor3 = if view.canBuy or view.owned
			then view.color:Lerp(rgb(37, 21, 59), 0.55)
			else rgb(45, 35, 58)
		rim.Transparency = if view.canBuy or view.owned then 0.1 else 0.75
	end
end

return Details
