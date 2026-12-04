--!strict

local Palette = {
	gradeName = "Festival Grade",
	tint = Color3.fromRGB(255, 250, 246),
	petal = Color3.fromRGB(255, 133, 186),
	honey = Color3.fromRGB(255, 203, 130),
	fill = {
		{
			ambient = Color3.fromRGB(137, 126, 147),
			outdoor = Color3.fromRGB(170, 156, 175),
			exposure = 0.34,
			brightness = 0.049,
			contrast = 0.12,
			saturation = 0.27,
		},
		{
			ambient = Color3.fromRGB(168, 158, 153),
			outdoor = Color3.fromRGB(187, 175, 166),
			exposure = 0.43,
			brightness = 0.069,
			contrast = 0.11,
			saturation = 0.29,
		},
		{
			ambient = Color3.fromRGB(159, 156, 173),
			outdoor = Color3.fromRGB(178, 174, 187),
			exposure = 0.42,
			brightness = 0.066,
			contrast = 0.11,
			saturation = 0.30,
		},
	},
	floorAccents = {
		Color3.fromRGB(223, 187, 248),
		Color3.fromRGB(246, 184, 111),
		Color3.fromRGB(151, 174, 253),
	},
}

function Palette.mood(accent: Color3): Color3
	return Palette.tint:Lerp(accent, 0.075)
end

return Palette
