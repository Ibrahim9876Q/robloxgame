--!strict
local TweenService = game:GetService("TweenService")
local Gui = require(script.Parent.Components.Gui)
local Cards = require(script.Parent.ShopCards)
local Art = require(script.Parent.ShopArt)
local Scope = require(script.Parent.Scope)

type Offer = {
	name: string,
	description: string,
	icon: string,
	top: Color3,
	bottom: Color3,
	buy: () -> (),
	details: (() -> ())?,
}
local WHITE = Color3.new(1, 1, 1)
local Featured = {}
export type Controls = {
	bundle: Cards.Price,
	skip: Cards.Price,
	luck: Cards.Price,
	status: (string) -> (),
	separatePrice: (string) -> (),
	animate: (boolean) -> (),
	fit: (boolean) -> (),
}

local function deal(parent: Frame, offer: Offer): (Frame, Cards.Price)
	local panel = Gui.frame(parent, offer.name, UDim2.fromScale(1, 1))
	Cards.round(panel, 17)
	Cards.fill(panel, offer.top, offer.bottom, 0)
	Gui.stroke(panel, WHITE, 2, 0.5)

	local bubble = Art.shape(panel, WHITE, 0.132, 0.5, 0.22, 0.67, 0, 0.5)
	bubble.BackgroundTransparency = 0.85
	Gui.square(bubble)
	Gui.stroke(bubble, WHITE, 2, 0.36)
	local icon = Art.mark(bubble, offer.icon, UDim2.fromScale(0.54, 0.54))
	icon.Position = UDim2.fromScale(0.23, 0.23)
	local title = Cards.label(
		panel,
		offer.name,
		UDim2.fromScale(0.49, if offer.details then 0.25 else 0.29),
		UDim2.fromScale(0.265, if offer.details then 0.14 else 0.21),
		25,
		true,
		true
	)
	Gui.textStroke(title, 2, panel)
	local description = Cards.label(
		panel,
		offer.description,
		UDim2.fromScale(0.49, if offer.details then 0.28 else 0.30),
		UDim2.fromScale(0.265, if offer.details then 0.41 else 0.46),
		14,
		false,
		true
	)
	description.TextColor3 = WHITE
	if offer.details then
		Cards.oddsLink(
			panel,
			UDim2.fromScale(0.46, 0.22),
			UDim2.fromScale(0.265, 0.72),
			offer.details,
			true
		)
	end
	local _, price =
		Cards.price(panel, UDim2.fromScale(0.21, 0.38), UDim2.fromScale(0.755, 0.31), offer.buy)
	return panel, price
end

function Featured.new(parent: Frame, buyBundle: () -> (), skip: Offer, luck: Offer): Controls
	local bundle = Gui.frame(parent, "CosmicStarter", UDim2.fromScale(0.62, 1))
	Cards.round(bundle, 21)
	Cards.fill(bundle, Color3.fromRGB(255, 138, 59), Color3.fromRGB(116, 42, 247), 3)
	local outline = Gui.stroke(bundle, Color3.fromRGB(255, 204, 104), 3)
	outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	Gui.stroke(bundle, Color3.fromRGB(255, 172, 98), 7, 0.82)
	local rays = Gui.frame(bundle, "Rays", UDim2.fromScale(1, 1))
	rays.ClipsDescendants = true
	for index = 1, 6 do
		Art.shape(rays, WHITE, 0.31 + index * 0.07, 0.52, 0.045, 1.35, 32).BackgroundTransparency =
			0.93
	end
	local sheen = Art.shape(rays, WHITE, 0.5, 0.5, 0.21, 1.6, 32)
	sheen.BackgroundTransparency = 0.93
	Gui.gradient(sheen, WHITE, WHITE, 0).Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.16),
		NumberSequenceKeypoint.new(1, 1),
	})

	local hero = Cards.orb(
		bundle,
		UDim2.fromScale(0.31, 0.77),
		UDim2.fromScale(0.82, 0.5),
		Color3.fromRGB(255, 88, 172),
		"sparkle",
		true
	)
	local pulse = Gui.scale(hero)
	local badge = Gui.frame(
		bundle,
		"Availability",
		UDim2.fromScale(0.37, 0.125),
		UDim2.fromScale(0.045, 0.09)
	)
	badge.BackgroundColor3, badge.BackgroundTransparency = Color3.fromRGB(63, 25, 63), 0.1
	Cards.round(badge, 14)
	local badgeText = Cards.label(
		badge,
		"ONE PER PLAYER",
		UDim2.fromScale(0.94, 0.9),
		UDim2.fromScale(0.03, 0.05),
		14,
		true
	)
	badgeText.TextColor3 = Cards.gold
	local title = Cards.label(
		bundle,
		"COSMIC STARTER",
		UDim2.fromScale(0.68, 0.24),
		UDim2.fromScale(0.044, 0.235),
		48,
		true,
		true
	)
	local subtitle = Cards.label(
		bundle,
		"BUNDLE",
		UDim2.fromScale(0.60, 0.22),
		UDim2.fromScale(0.044, 0.43),
		47,
		true,
		true
	)
	subtitle.TextColor3 = Cards.gold
	Gui.textStroke(title, 3, bundle)
	Gui.textStroke(subtitle, 3, bundle)
	local bundleDesc = Cards.label(
		bundle,
		"2x Essence  +  Auto Collect  +  500 Tokens",
		UDim2.fromScale(0.64, 0.12),
		UDim2.fromScale(0.045, 0.65),
		17,
		true,
		true
	)
	bundleDesc.TextColor3 = Color3.fromRGB(255, 237, 202)
	local _, bundlePrice =
		Cards.price(bundle, UDim2.fromScale(0.25, 0.21), UDim2.fromScale(0.045, 0.766), buyBundle)
	local value = Cards.label(
		bundle,
		"",
		UDim2.fromScale(0.29, 0.17),
		UDim2.fromScale(0.31, 0.795),
		15,
		true,
		true
	)
	value.TextColor3 = Color3.fromRGB(255, 237, 202)
	local skipPanel, skipPrice = deal(parent, skip)
	local luckPanel, luckPrice = deal(parent, luck)

	local playing = false
	local tweens: { Tween } = {}
	local function animate(active: boolean)
		if active == playing then
			return
		end
		playing = active
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
		pulse.Scale, hero.Rotation = 1, 0
		sheen.Visible = active
		sheen.Position = UDim2.fromScale(-0.27, 0.5)
		if active then
			tweens[1] = TweenService:Create(
				pulse,
				TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Scale = 1.055 }
			)
			tweens[2] = TweenService:Create(
				hero,
				TweenInfo.new(3.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Rotation = 12 }
			)
			tweens[3] = TweenService:Create(
				sheen,
				TweenInfo.new(
					2.7,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.InOut,
					-1,
					false,
					1.5
				),
				{ Position = UDim2.fromScale(1.26, 0.5) }
			)
			for _, tween in tweens do
				tween:Play()
			end
		end
	end
	sheen.Visible = false
	Scope.new(parent).onDestroy(function()
		animate(false)
	end)

	return {
		bundle = bundlePrice,
		skip = skipPrice,
		luck = luckPrice,
		status = function(text: string)
			badgeText.Text = text
		end,
		separatePrice = function(text: string)
			value.Text = text
		end,
		animate = animate,
		fit = function(compact: boolean)
			bundle.Size = UDim2.fromScale(if compact then 1 else 0.614, if compact then 0.48 else 1)
			skipPanel.Size =
				UDim2.fromScale(if compact then 1 else 0.371, if compact then 0.231 else 0.475)
			skipPanel.Position =
				UDim2.fromScale(if compact then 0 else 0.629, if compact then 0.51 else 0)
			luckPanel.Size = skipPanel.Size
			luckPanel.Position =
				UDim2.fromScale(if compact then 0 else 0.629, if compact then 0.769 else 0.525)
		end,
	}
end

return Featured
