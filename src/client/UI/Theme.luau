--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local StateController = require(script.Parent.Parent.Controllers.StateController)

local Theme = {
	ink = Color3.fromRGB(7, 9, 19),
	surface = Color3.fromRGB(16, 20, 36),
	raised = Color3.fromRGB(28, 36, 57),
	line = Color3.fromRGB(69, 82, 112),
	text = Color3.fromRGB(247, 249, 255),
	muted = Color3.fromRGB(181, 190, 213),
	success = Color3.fromRGB(101, 245, 172),
	error = Color3.fromRGB(255, 122, 144),
	rare = Color3.fromRGB(226, 146, 255),
	gold = Color3.fromRGB(255, 217, 128),
	typeSize = table.freeze({ caption = 15, body = 20, value = 30, heading = 44 }),
	display = Font.new(
		"rbxasset://fonts/families/Montserrat.json",
		Enum.FontWeight.Heavy,
		Enum.FontStyle.Italic
	),
	bold = Font.new(
		"rbxasset://fonts/families/Montserrat.json",
		Enum.FontWeight.Bold,
		Enum.FontStyle.Italic
	),
	body = Font.new(
		"rbxasset://fonts/families/Montserrat.json",
		Enum.FontWeight.Bold,
		Enum.FontStyle.Italic
	),
	quick = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	soft = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	pop = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	currencies = {} :: { [string]: Types.CurrencyDef },
	zones = {} :: { [string]: Types.ZoneDef },
	titles = {} :: { [string]: Types.TitleDef },
}

for _, def in Config.Currencies do
	Theme.currencies[def.id] = def
end
for _, def in Config.Zones do
	Theme.zones[def.id] = def
end
for _, def in Config.Titles do
	Theme.titles[def.id] = def
end

function Theme.tier(index: number): Types.EssenceTierDef
	return Config.EssenceTiers[index] or Config.EssenceTiers[1]
end

function Theme.readable(color: Color3): Color3
	return color:Lerp(Theme.text, 0.28)
end

function Theme.vivid(accent: Color3): Color3
	local hue, saturation, value = accent:ToHSV()
	if saturation < 0.16 then
		return accent:Lerp(Color3.fromRGB(102, 151, 255), 0.42)
	end
	return Color3.fromHSV(hue, math.max(0.55, saturation), math.max(0.77, value))
end

function Theme.currencyColor(id: Types.CurrencyId, tier: number): Color3
	return if id == "essence" then Theme.tier(tier).color else Theme.currencies[id].color
end

function Theme.balance(data: Types.PlayerData, id: Types.CurrencyId): Types.BigNum
	return data.currencies[id]
end

function Theme.reduced(): boolean
	local state = StateController.get()
	return state ~= nil and state.data.settings.reducedEffects
end

function Theme.fraction(value: Types.BigNum, goal: Types.BigNum): number
	if BigNum.lte(goal, BigNum.zero()) or BigNum.gte(value, goal) then
		return 1
	end
	return math.max(0, BigNum.toNumber(BigNum.div(value, goal)))
end

function Theme.tween(object: Instance, info: TweenInfo, properties: { [string]: unknown }): Tween
	local tween = TweenService:Create(object, info, properties)
	tween:Play()
	return tween
end

return Theme
