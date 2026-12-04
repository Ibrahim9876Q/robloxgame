--!strict
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Assets = require(script.Parent.Parent.Config.Assets)
local Motion = require(script.Parent.Motion)
local RollBurstMesh = require(script.Parent.RollBurstMesh)

local RollBurst = {}
local white = Color3.new(1, 1, 1)
local center = UDim2.fromScale(0.5, 0.5)
local spark = "rbxasset://textures/particles/sparkles_main.dds"
local band = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.4, 1),
	NumberSequenceKeypoint.new(0.49, 0.12),
	NumberSequenceKeypoint.new(0.53, 0.42),
	NumberSequenceKeypoint.new(0.65, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local function tween(target: Instance, duration: number, goals: { [string]: unknown })
	TweenService:Create(target, TweenInfo.new(duration, Enum.EasingStyle.Quart), goals):Play()
end

local function panel(parent: GuiObject, name: string, z: number): Frame
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.ZIndex = z
	layer.Active = false
	layer.Parent = parent
	return layer
end

local function image(parent: GuiObject, texture: string, tint: Color3, diameter: number): ImageLabel
	local sprite = Instance.new("ImageLabel")
	sprite.AnchorPoint = Vector2.new(0.5, 0.5)
	sprite.Position = center
	sprite.Size = UDim2.fromScale(diameter, diameter)
	sprite.BackgroundTransparency = 1
	sprite.Image = texture
	sprite.ImageColor3 = tint
	sprite.ZIndex = parent.ZIndex + 1
	sprite.Parent = parent
	return sprite
end

local function ring(parent: GuiObject, tint: Color3, diameter: number, duration: number)
	local outline = panel(parent, "ExpandingRing", parent.ZIndex)
	outline.AnchorPoint = Vector2.new(0.5, 0.5)
	outline.Position = center
	outline.Size = UDim2.fromScale(0.12, 0.12)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = outline
	local stroke = Instance.new("UIStroke")
	stroke.Color = tint
	stroke.Thickness = 2.5
	stroke.Transparency = 0.12
	stroke.Parent = outline
	tween(outline, duration, { Size = UDim2.fromScale(diameter, diameter) })
	tween(stroke, duration, { Transparency = 1, Thickness = 0.75 })
end

local function sheets(parent: GuiObject, tint: Color3, duration: number, diameter: number): boolean
	local shockwave = Assets.Flipbooks.shockwave.body
	local sparkle = Assets.Flipbooks.sparkle.core
	local wave = if shockwave and shockwave ~= ""
		then image(parent, shockwave, tint, diameter)
		else nil
	local shards = if sparkle and sparkle ~= ""
		then image(parent, sparkle, tint:Lerp(white, 0.68), diameter)
		else nil
	if not wave and not shards then
		return false
	end
	local rect = Vector2.new(256, 256)
	if wave then
		wave.ImageRectSize = rect
	end
	if shards then
		shards.ImageRectSize = rect
	end
	local cursor = Instance.new("NumberValue")
	cursor.Parent = parent
	cursor.Changed:Connect(function(value)
		local i = math.min(15, math.floor(value))
		local offset = Vector2.new((i % 4) * 256, math.floor(i / 4) * 256)
		if wave then
			wave.ImageRectOffset = offset
		end
		if shards then
			shards.ImageRectOffset = offset
		end
	end)
	TweenService:Create(cursor, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Value = 16 })
		:Play()
	return wave ~= nil
end

function RollBurst.play(frame: GuiObject, rarityColor: Color3, tier: number)
	local old = frame:FindFirstChild("RollBurst")
	if old then
		old:Destroy()
	end
	local rank = math.clamp(tier, 1, 8)
	local reduced = Motion.isReduced()
	local duration = if reduced then 0.26 else 0.38 + rank * 0.043
	local hot = rarityColor:Lerp(white, 0.65)
	local overlay = panel(frame, "RollBurst", frame.ZIndex + 2)
	overlay.ClipsDescendants = true
	local flash = panel(overlay, "Flash", overlay.ZIndex)
	flash.BackgroundColor3 = hot
	flash.BackgroundTransparency = if reduced then 0.82 else 0.79 - rank * 0.039
	local flashGradient = Instance.new("UIGradient")
	flashGradient.Color = ColorSequence.new(rarityColor, white)
	flashGradient.Transparency = NumberSequence.new(0.16, 0.64)
	flashGradient.Rotation = 18
	flashGradient.Parent = flash
	tween(flash, 0.14 + rank * 0.015, { BackgroundTransparency = 1 })

	local shine = panel(overlay, "Shine", overlay.ZIndex + 1)
	shine.BackgroundColor3 = white
	shine.BackgroundTransparency = if reduced then 0.83 else 0.44
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = band
	gradient.Rotation = -19
	gradient.Offset = Vector2.new(-1.2, 0)
	gradient.Parent = shine
	TweenService:Create(gradient, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Offset = Vector2.new(1.2, 0),
	}):Play()
	tween(shine, duration, { BackgroundTransparency = 1 })

	if not reduced then
		local square = panel(overlay, "Impact", overlay.ZIndex + 1)
		square.AnchorPoint = Vector2.new(0.5, 0.5)
		square.Position = center
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.Parent = square
		local diameter = 0.62 + rank * 0.045
		local mesh = RollBurstMesh.play(square, rarityColor, rank, duration)
		if not mesh and not sheets(square, rarityColor, duration, diameter) then
			ring(square, hot, diameter, duration * 0.86)
		end
		local count = if mesh then 2 + math.floor(rank * 0.45) else 4 + math.floor(rank * 1.5)
		for i = 1, count do
			local angle = i * math.pi * 2 / count + 0.16 * math.sin(i * 8.7)
			local distance = diameter * (0.29 + 0.12 * (i % 3) / 2)
			local size = 0.15 + rank * 0.009 + (i % 3) * 0.031
			local shard = image(square, spark, if i % 3 == 0 then rarityColor else hot, size)
			shard.Rotation = math.deg(angle) + 45
			tween(shard, duration * (0.72 + 0.065 * (i % 4)), {
				ImageTransparency = 1,
				Position = UDim2.fromScale(
					0.5 + math.cos(angle) * distance,
					0.5 + math.sin(angle) * distance
				),
				Size = UDim2.fromScale(size * 0.1, size * 0.1),
			})
		end
	end
	Debris:AddItem(overlay, duration + 0.04)
end

return RollBurst
