--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

local Feedback = {
	confirmed = Signal.new() :: Signal.Signal<string, boolean>,
}

local FLASH = TweenInfo.new(0.46, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SPARKS = {
	Vector2.new(0.12, 0.23),
	Vector2.new(0.22, 0.71),
	Vector2.new(0.42, 0.14),
	Vector2.new(0.63, 0.79),
	Vector2.new(0.77, 0.20),
	Vector2.new(0.89, 0.55),
	Vector2.new(0.94, 0.33),
}

function Feedback.bind(root: Frame): (Color3, boolean) -> ()
	local scale = Gui.scale(root)
	local burst: Frame? = nil
	local pop: Tween? = nil
	local scope = Scope.new(root)
	scope.onDestroy(function()
		if pop then
			pop:Cancel()
		end
	end)

	return function(accent, reduced)
		if pop then
			pop:Cancel()
		end
		if burst then
			burst:Destroy()
		end
		if not reduced then
			scale.Scale = 1.065
			pop = Theme.tween(scale, Theme.pop, { Scale = 1 })
		else
			scale.Scale = 1
		end

		local tint = Theme.vivid(accent):Lerp(Theme.text, 0.40)
		local overlay = Gui.frame(root, "PurchaseFlash", UDim2.fromScale(1, 1))
		overlay.ZIndex = 3
		burst = overlay
		Gui.corner(overlay, 17)
		local stroke = Gui.stroke(overlay, tint, 5, 0.07)
		overlay.BackgroundColor3 = tint
		overlay.BackgroundTransparency = if reduced then 0.92 else 0.80

		local effect = Scope.new(overlay)
		local tweens: { Tween } = {
			Theme.tween(stroke, FLASH, { Transparency = 1, Thickness = 9 }),
			Theme.tween(overlay, FLASH, { BackgroundTransparency = 1 }),
		}
		if not reduced then
			for index, target in SPARKS do
				local size = math.clamp(root.AbsoluteSize.Y * 0.065, 7, 18)
				local spark = Gui.frame(
					overlay,
					"Spark",
					UDim2.fromOffset(size, size),
					UDim2.fromScale(
						0.26 + (target.X - 0.26) * 0.38,
						0.30 + (target.Y - 0.30) * 0.38
					)
				)
				spark.AnchorPoint = Vector2.new(0.5, 0.5)
				spark.Rotation = 45
				spark.BackgroundColor3 = if index % 2 == 0 then tint else Theme.text
				Gui.corner(spark, 2)
				table.insert(
					tweens,
					Theme.tween(spark, FLASH, {
						Position = UDim2.fromScale(target.X, target.Y),
						Size = UDim2.fromOffset(2, 2),
						Rotation = 105,
						BackgroundTransparency = 1,
					})
				)
			end
		end
		effect.add(tweens[2].Completed:Once(function()
			overlay:Destroy()
		end))
		effect.onDestroy(function()
			if burst == overlay then
				burst = nil
			end
			for _, tween in tweens do
				tween:Cancel()
			end
		end)
	end
end

return Feedback
