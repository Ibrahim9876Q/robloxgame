--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Gui = require(script.Parent.Components.Gui)
local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local KitMotion = require(script.Parent.Kit.Motion)

local RuneGainMotion = {}
local SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local SPIN = TweenInfo.new(0.40, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PUNCH = TweenInfo.new(0.33, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FLASH = TweenInfo.new(0.23, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local REST = UDim2.fromScale(1, 0.5)
local CENTER = UDim2.fromScale(0.5, 0.5)
type Play = (GuiObject, Color3, number) -> ()
local checkedModule: ModuleScript? = nil
local playBurst: Play? = nil

local function useSharedBurst(parent: Frame, color: Color3, rarity: number): boolean
	local module = Shared.Effects:FindFirstChild("RollBurst")
	if not module or not module:IsA("ModuleScript") then
		return false
	end
	if checkedModule ~= module then
		checkedModule = module
		playBurst = nil
		local ok, result: unknown = pcall(require, module)
		if ok and type(result) == "table" then
			local play = (result :: { play: unknown }).play
			if type(play) == "function" then
				playBurst = play :: Play
			end
		end
	end
	return playBurst ~= nil and pcall(playBurst, parent, color, rarity)
end

function RuneGainMotion.new(
	card: Frame,
	icon: Frame,
	amount: TextLabel
): ((Color3, number, boolean, boolean) -> (), () -> ())
	local scale = Gui.scale(card)
	local tileScale = Gui.scale(icon)
	local amountScale = Gui.scale(amount)
	local accents = Gui.frame(card, "ArrivalHighlights", UDim2.fromScale(1, 1))
	accents.ZIndex = 2
	accents.ClipsDescendants = true
	local flash = Gui.frame(accents, "ArrivalFlash", UDim2.fromScale(1, 1))
	local sheen = Gui.gradient(flash, Theme.text, Theme.text, 27)
	local sweep, stopSweep = KitMotion.sweep(accents, 0.34)
	local effects = Gui.frame(accents, "GainEffects", UDim2.fromScale(1, 1))
	local ring = Gui.frame(accents, "FallbackRing", UDim2.fromScale(0.2, 0.2), CENTER)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.square(ring)
	Gui.corner(ring, 0).CornerRadius = UDim.new(0.5, 0)
	local ringStroke = Gui.stroke(ring, Theme.text, 4, 1)

	local tweens: { Tween } = {}
	local punch: Tween? = nil
	local function resetArrival()
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
		stopSweep()
		effects:ClearAllChildren()
		flash.BackgroundTransparency = 1
		ringStroke.Transparency = 1
		card.Position = REST
		scale.Scale = 1
		tileScale.Scale = 1
		icon.Rotation = 0
	end

	local function reset()
		resetArrival()
		if punch then
			punch:Cancel()
			punch = nil
		end
		amountScale.Scale = 1
	end
	Scope.new(card).onDestroy(reset)

	local function play(color: Color3, tier: number, featured: boolean, fresh: boolean)
		if punch then
			punch:Cancel()
		end
		amountScale.Scale = if featured then 0.68 else 0.84
		punch = Theme.tween(amountScale, PUNCH, { Scale = 1 })
		if not fresh and not featured then
			return
		end

		resetArrival()
		if fresh then
			card.Position = UDim2.new(1, 36, 0.5, 0)
			scale.Scale = if featured then 0.84 else 0.91
			table.insert(tweens, Theme.tween(card, SLIDE, { Position = REST }))
			table.insert(tweens, Theme.tween(scale, PUNCH, { Scale = 1 }))
		end
		tileScale.Scale = if featured then 0.57 else 0.76
		icon.Rotation = if featured then -300 else -130
		table.insert(tweens, Theme.tween(icon, SPIN, { Rotation = 0 }))
		table.insert(tweens, Theme.tween(tileScale, PUNCH, { Scale = 1 }))

		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = if featured then 0.31 else 0.6
		sheen.Color = ColorSequence.new(color, Theme.text)
		table.insert(tweens, Theme.tween(flash, FLASH, { BackgroundTransparency = 1 }))
		sweep()
		if not featured or useSharedBurst(effects, color, tier) then
			return
		end

		local rarityBoost = tier >= 4
		local burst = if rarityBoost
			then TweenInfo.new(0.58, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
			else SLIDE
		ring.Size = UDim2.fromScale(0.18, 0.18)
		ringStroke.Color = color:Lerp(Theme.text, 0.42)
		ringStroke.Transparency = 0.08
		local diameter = if rarityBoost then 1.55 else 1.14
		table.insert(
			tweens,
			Theme.tween(ring, burst, { Size = UDim2.fromScale(diameter, diameter) })
		)
		table.insert(tweens, Theme.tween(ringStroke, burst, { Transparency = 1 }))
	end
	return play, reset
end

return RuneGainMotion
