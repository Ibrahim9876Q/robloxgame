--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)

local PlazaFinish = {}
local BRICK = Color3.fromRGB(149, 109, 87)
local STONE = Color3.fromRGB(99, 76, 73)

function PlazaFinish.court(
	parent: Instance,
	name: string,
	foot: CFrame,
	width: number,
	depth: number,
	accent: Color3
): Part
	local court = Build.part(
		parent,
		name,
		Vector3.new(width, 1.1, depth),
		foot * CFrame.new(0, -0.34, 0),
		Enum.Material.Brick,
		BRICK:Lerp(accent, 0.12),
		true
	)
	court.CastShadow = false
	court:SetAttribute("MapCourt", true)
	for _, side in { -1, 1 } do
		local x = side * (width / 2 - 0.63)
		Build.part(
			parent,
			"Plaza Coping",
			Vector3.new(1.15, 0.24, depth - 0.3),
			foot * CFrame.new(x, 0.22, 0),
			Enum.Material.Slate,
			STONE
		)
		Build.part(
			parent,
			"Plaza Inlay",
			Vector3.new(0.25, 0.075, depth - 1.4),
			foot * CFrame.new(x, 0.37, 0),
			Enum.Material.Neon,
			accent
		)
	end
	return court
end

function PlazaFinish.boardCourt(
	parent: Instance,
	name: string,
	width: number,
	depth: number,
	accent: Color3
)
	local site = Layout.boardSites()[name]
	PlazaFinish.court(
		parent,
		name .. " Plaza",
		site.foot * CFrame.new(0, 0, -depth / 2 + 3),
		width,
		depth,
		accent
	)
end

function PlazaFinish.promenade(parent: Instance, origin: Vector3, accent: Color3, floor: number)
	local center = CFrame.new(origin + Vector3.new(2, 0, 6))
	local base = Build.part(
		parent,
		"Arrival Plaza Foundation",
		Vector3.new(74.4, 1.3, 56.4),
		center * CFrame.new(0, -0.48, 0),
		Enum.Material.Sandstone,
		Color3.fromRGB(165, 140, 121),
		true
	)
	base.CastShadow = false
	base:SetAttribute("MapCourt", true)
	local limestone = if floor == 2
		then Color3.fromRGB(210, 184, 144)
		else Color3.fromRGB(171, 172, 205)
	local sandstone = if floor == 2
		then Color3.fromRGB(179, 125, 107)
		else Color3.fromRGB(146, 133, 172)
	for row = 0, 3 do
		for column = 0, 5 do
			local border = row == 0 or row == 3 or column == 0 or column == 5
			local hue = (if border then sandstone else limestone):Lerp(
				accent,
				((row * 5 + column * 7) % 5) * 0.048
			)
			Build.part(
				parent,
				"Stone Plaza Setts",
				Vector3.new(12.12, 0.07, 13.78),
				center * CFrame.new((column - 2.5) * 12.24, 0.195, (row - 1.5) * 13.92),
				if border then Enum.Material.Brick else Enum.Material.Limestone,
				hue
			)
		end
	end
	for _, side in { -1, 1 } do
		for _, z in { -17, 22 } do
			local planted = center * CFrame.new(side * 35.1, 0.19, z)
			Build.part(
				parent,
				"Mosaic Edge Block",
				Vector3.new(1.17, 0.65, 10.8),
				planted * CFrame.new(0, 0.25, 0),
				Enum.Material.Slate,
				sandstone:Lerp(Build.slate, 0.3)
			)
			Build.part(
				parent,
				"Mosaic Edge Inlay",
				Vector3.new(0.33, 0.075, 9.7),
				planted * CFrame.new(0, 0.61, 0),
				Enum.Material.Neon,
				accent
			)
		end
	end
end

return PlazaFinish
