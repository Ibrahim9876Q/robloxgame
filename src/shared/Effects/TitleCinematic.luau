--!strict
local TweenService = game:GetService("TweenService")

local Sigil = require(script.Parent.Sigil)

export type Effect = { land: () -> (), destroy: () -> () }

local TitleCinematic = {}
local NIGHT = Color3.fromRGB(5, 7, 18)
local WHITE = Color3.fromRGB(238, 247, 255)

local function frame(parent: Instance, name: string, size: UDim2): Frame
	local object = Instance.new("Frame")
	object.Name = name
	object.Size = size
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	object.Position = UDim2.fromScale(0.5, 0.5)
	object.BorderSizePixel = 0
	object.BackgroundTransparency = 1
	object.Parent = parent
	return object
end

function TitleCinematic.start(
	parent: PlayerGui,
	primary: Color3,
	secondary: Color3,
	build: number,
	power: number
): Effect
	local screen = Instance.new("ScreenGui")
	screen.Name = "UltraRareBackdrop"
	screen.DisplayOrder = 34
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	screen.ResetOnSpawn = false

	local back = frame(screen, "ColorField", UDim2.fromScale(1, 1))
	back.BackgroundColor3 = WHITE
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, secondary:Lerp(NIGHT, 0.78)),
		ColorSequenceKeypoint.new(0.54, NIGHT),
		ColorSequenceKeypoint.new(1, primary:Lerp(NIGHT, 0.64)),
	})
	gradient.Rotation = 24
	gradient.Offset = Vector2.new(-0.24, 0)
	gradient.Parent = back

	local sky = frame(screen, "Convergence", UDim2.fromScale(1, 1.42))
	local round = Instance.new("UIAspectRatioConstraint")
	round.AspectRatio = 1
	round.Parent = sky
	local glow = Sigil.image(sky, "glow", primary, 1.7, 0.89, 1)
	local orbit = Sigil.image(sky, "galaxy", secondary, 2.0, 1, 2)
	orbit.Rotation = -100
	local ring = Sigil.image(sky, "shockwave", primary, 1.7, 1, 3)
	ring.Rotation = 35
	local crown = Sigil.image(sky, "vortex", secondary, 1.4, 1, 3)
	crown.Rotation = 90
	local glints: { Frame } = {}
	for index = 1, 8 + math.floor(power * 14) do
		local angle = index * 2.39996
		local distance = 0.52 + (index % 5) * 0.15
		local sparkle = frame(sky, "Starlight", UDim2.fromScale(0.055, 0.004))
		sparkle.ZIndex = 4
		sparkle.Position =
			UDim2.fromScale(0.5 + math.cos(angle) * distance, 0.5 + math.sin(angle) * distance)
		sparkle.Rotation = math.deg(angle)
		sparkle.BackgroundColor3 = primary:Lerp(secondary, (index % 4) / 3)
		table.insert(glints, sparkle)
	end

	local tweens: { Tween } = {}
	local function play(object: Instance, info: TweenInfo, goal: { [string]: unknown })
		local tween = TweenService:Create(object, info, goal)
		table.insert(tweens, tween)
		tween:Play()
	end
	local function cancel()
		for _, tween in tweens do
			tween:Cancel()
			tween:Destroy()
		end
		table.clear(tweens)
	end

	screen.Parent = parent
	local pull = TweenInfo.new(build, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	play(back, TweenInfo.new(build * 0.6, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.11 })
	play(gradient, pull, { Offset = Vector2.new(0.22, 0) })
	play(
		glow,
		pull,
		{ ImageTransparency = 0.56 - power * 0.12, Size = UDim2.fromScale(0.85, 0.85) }
	)
	play(
		orbit,
		pull,
		{ Size = UDim2.fromScale(0.92, 0.92), ImageTransparency = 0.38, Rotation = -8 }
	)
	play(
		ring,
		pull,
		{ Size = UDim2.fromScale(0.56, 0.56), ImageTransparency = 0.35, Rotation = -10 }
	)
	play(crown, pull, { Size = UDim2.fromScale(0.42, 0.42), ImageTransparency = 0.5, Rotation = 5 })
	for index, sparkle in glints do
		local angle = index * 2.39996
		play(sparkle, pull, {
			Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.2, 0.5 + math.sin(angle) * 0.2),
			Size = UDim2.fromScale(0.018, 0.003),
			BackgroundTransparency = 0.22,
		})
	end

	return {
		land = function()
			cancel()
			local swell = TweenInfo.new(1.12 + power * 0.62, Enum.EasingStyle.Quint)
			local stain = frame(screen, "ColorFlood", UDim2.fromScale(1, 1))
			stain.ZIndex = 5
			stain.BackgroundColor3 = primary:Lerp(secondary, 0.48)
			stain.BackgroundTransparency = 0.60 - power * 0.16
			local color = gradient:Clone()
			color.Color = ColorSequence.new(secondary, primary)
			color.Parent = stain
			play(stain, swell, { BackgroundTransparency = 1 })
			play(glow, swell, { Size = UDim2.fromScale(2.8, 2.8), ImageTransparency = 0.79 })
			play(
				ring,
				swell,
				{ Size = UDim2.fromScale(2.3 + power, 2.3 + power), ImageTransparency = 1 }
			)
			play(
				crown,
				swell,
				{ Size = UDim2.fromScale(1.2, 1.2), ImageTransparency = 0.57, Rotation = -18 }
			)
			play(
				orbit,
				TweenInfo.new(3.8, Enum.EasingStyle.Sine),
				{ Size = UDim2.fromScale(1.5, 1.5), Rotation = 38 }
			)
			for index, sparkle in glints do
				local angle = index * 2.39996
				local distance = 0.78 + (index % 5) * 0.18 + power * 0.2
				play(sparkle, swell, {
					Position = UDim2.fromScale(
						0.5 + math.cos(angle) * distance,
						0.5 + math.sin(angle) * distance
					),
					Size = UDim2.fromScale(0.10, 0.004),
					BackgroundTransparency = 1,
				})
			end
		end,
		destroy = function()
			cancel()
			screen:Destroy()
		end,
	}
end

return TitleCinematic
