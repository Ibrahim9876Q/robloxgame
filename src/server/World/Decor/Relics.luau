--!strict

local CollectionService = game:GetService("CollectionService")

local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local Relics = {}
type Theme = Themes.Theme
local V = Vector3.new
local stone = Enum.Material.Slate
local neon = Enum.Material.Neon
local diamond = CFrame.Angles(0, 0, math.pi / 4)
local upright = CFrame.Angles(0, 0, math.pi / 2)

local part = Geometry.partAt

function Relics.mushroom(model: Model, frame: CFrame, theme: Theme)
	for index = -1, 1 do
		local height = 1.3 + (1 - math.abs(index)) * 0.7 + index * 0.24
		local pose = frame
			* CFrame.new(index * 0.99, -0.05, index * 0.53)
			* CFrame.Angles(0, 0, index * -0.19)
		part(
			model,
			pose,
			"Mushroom Stalk",
			V(height, 0.43, 0.43),
			V(0, height / 2, 0),
			stone,
			theme.tip,
			upright,
			Enum.PartType.Cylinder
		)
		part(
			model,
			pose,
			"Mushroom Crown",
			V(1.5, 0.57, 1.5) * height * 0.72,
			V(0, height + 0.18, 0),
			neon,
			theme.leaf:Lerp(theme.glow, 0.49),
			nil,
			Enum.PartType.Ball
		)
	end
end

function Relics.rune(model: Model, frame: CFrame, theme: Theme)
	local slab = frame * CFrame.new(0, 1.5, 0) * CFrame.Angles(0.10, 0, -0.14)
	Geometry.foundationAt(
		model,
		frame,
		"Broken Foot",
		V(2.38, 0.52, 1.62),
		V(0, 0.19, 0),
		stone,
		theme.stone
	)
	part(model, slab, "Standing Rune Stone", V(1.52, 2.97, 0.78), V(0, 0, 0), stone, theme.paint)
	part(
		model,
		slab,
		"Split Crest",
		V(1.53, 0.83, 0.78),
		V(0, 1.82, 0),
		stone,
		theme.stone,
		nil,
		Enum.PartType.Wedge
	)
	part(
		model,
		slab,
		"Rune Seal",
		V(0.47, 0.47, 0.09),
		V(0, 0.55, -0.42),
		neon,
		theme.glow,
		diamond
	)
	part(model, slab, "Rune Inlay", V(0.11, 0.92, 0.09), V(0, -0.38, -0.42), neon, theme.glow)
	part(model, slab, "Rune Crosspiece", V(0.65, 0.11, 0.09), V(0, -0.33, -0.42), neon, theme.glow)
end

function Relics.orb(model: Model, frame: CFrame, theme: Theme)
	Geometry.foundationAt(
		model,
		frame,
		"Orb Plinth",
		V(3.21, 0.59, 3.21),
		V(0, 0.25, 0),
		stone,
		theme.stone
	)
	part(
		model,
		frame,
		"Embossed Column",
		V(1.63, 1.54, 1.63),
		V(0, 1.16, 0),
		stone,
		theme.paint,
		CFrame.Angles(0, math.pi / 4, 0)
	)
	part(
		model,
		frame,
		"Orb Bowl",
		V(0.44, 2.65, 2.65),
		V(0, 2.05, 0),
		stone,
		theme.stone,
		upright,
		Enum.PartType.Cylinder
	)
	part(
		model,
		frame,
		"Orb Seal",
		V(0.09, 1.76, 1.76),
		V(0, 2.3, 0),
		neon,
		theme.glow,
		upright,
		Enum.PartType.Cylinder
	)
	local orb = part(
		model,
		frame,
		"Suspended Orb",
		V(1.52, 1.52, 1.52),
		V(0, 3.87, 0),
		neon,
		theme.tip,
		nil,
		Enum.PartType.Ball
	)
	CollectionService:AddTag(orb, "DecorOrb")
end

function Relics.statue(model: Model, frame: CFrame, theme: Theme, elevated: boolean?)
	local size, center = V(3.0, 0.52, 2.65), V(0, 0.2, 0)
	if elevated then
		part(model, frame, "Guardian Plinth", size, center, stone, theme.stone)
	else
		Geometry.foundationAt(model, frame, "Guardian Plinth", size, center, stone, theme.stone)
	end
	part(model, frame, "Guardian Base", V(2.44, 0.37, 1.84), V(0, 0.59, 0), stone, theme.paint)
	part(model, frame, "Guardian Mantle", V(1.43, 2.29, 0.92), V(0, 1.89, 0.07), stone, theme.stone)
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Guardian Shoulder",
			V(0.75, 1.49, 0.76),
			V(side * 0.93, 2.39, 0),
			stone,
			theme.paint,
			CFrame.Angles(0, 0, side * -0.35)
		)
	end
	part(model, frame, "Guardian Mask", V(0.93, 0.9, 0.82), V(0, 3.31, 0.03), stone, theme.stone)
	part(
		model,
		frame,
		"Crest Jewel",
		V(0.54, 0.54, 0.1),
		V(0, 2.4, -0.44),
		neon,
		theme.glow,
		diamond
	)
	part(
		model,
		frame,
		"Guardian Diadem",
		V(0.8, 0.44, 0.77),
		V(0, 3.94, 0.04),
		stone,
		theme.paint,
		nil,
		Enum.PartType.Wedge
	)
end

function Relics.glyph(model: Model, frame: CFrame, theme: Theme)
	-- Opaque parts with a low profile create a crisp floor inlay without a texture asset.
	part(
		model,
		frame,
		"Glyph Stone",
		V(3.8, 0.14, 3.8),
		V(0, 0.016, 0),
		stone,
		theme.stone,
		CFrame.Angles(0, math.pi / 4, 0)
	)
	local points = { V(0, 0.104, -1.65), V(1.65, 0.104, 0), V(0, 0.104, 1.65), V(-1.65, 0.104, 0) }
	for index, point in points do
		Geometry.stroke(
			model,
			"Glyph Rim",
			frame:PointToWorldSpace(point),
			frame:PointToWorldSpace(points[index % #points + 1]),
			0.12,
			0.04,
			neon,
			theme.glow
		)
	end
	part(
		model,
		frame,
		"Glyph Mark",
		V(1.21, 0.04, 0.15),
		V(0, 0.104, 0),
		neon,
		theme.tip,
		CFrame.Angles(0, math.pi / 4, 0)
	)
	part(
		model,
		frame,
		"Glyph Mark",
		V(1.21, 0.04, 0.15),
		V(0, 0.104, 0),
		neon,
		theme.tip,
		CFrame.Angles(0, -math.pi / 4, 0)
	)
end

return Relics
