--!strict
local TweenService = game:GetService("TweenService")

local BURST = TweenInfo.new(0.43, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local COLORS = { Color3.fromRGB(255, 218, 116), Color3.fromRGB(255, 164, 221) }

return function(parent: GuiObject)
	for index = 1, 7 do
		local angle = index * math.pi * 2 / 7
		local dx, dy = math.cos(angle) * 42, math.sin(angle) * 32
		local speck = Instance.new("Frame")
		speck.Name = "PurchaseSpark"
		speck.AnchorPoint = Vector2.new(0.5, 0.5)
		speck.Position = UDim2.fromScale(0.5, 0.5)
		speck.Size = UDim2.fromOffset(6, 6)
		speck.Rotation = 45
		speck.BorderSizePixel = 0
		speck.BackgroundColor3 = COLORS[index % #COLORS + 1]
		speck.ZIndex = 4
		speck.Parent = parent
		local move = TweenService:Create(speck, BURST, {
			Position = UDim2.new(0.5, dx, 0.5, dy),
			Rotation = 110,
			Size = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
		})
		move.Completed:Once(function()
			speck:Destroy()
		end)
		move:Play()
	end
end
