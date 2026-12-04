--!strict

local CollectionService = game:GetService("CollectionService")

local Visuals = require(script.Parent.Parent.PropVisuals)
local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local Relics = {}
type Theme = Themes.Theme
local V = Vector3.new
local stone = Enum.Material.Slate
local neon = Enum.Material.Neon
local diamond = CFrame.Angles(0, 0, math.pi / 4)
local porcelain = Color3.fromRGB(247, 239, 226)

local part = Geometry.partAt

function Relics.mushroom(model: Model, frame: CFrame, theme: Theme, cluster: boolean?)
	local key = if cluster then "mushroom_ring" else "mushroom"
	Visuals.place(model, key, frame, {
		name = "Sculpted Mushroom Stems",
		color = porcelain:Lerp(theme.tip, 0.28),
		fallbackColor = theme.stone,
	})
	Visuals.place(model, key .. "_caps", frame, {
		name = "Luminous Mushroom Caps",
		material = neon,
		color = theme.leaf:Lerp(theme.glow, 0.48),
	})
end

function Relics.rune(model: Model, frame: CFrame, theme: Theme)
	local foundation = Geometry.foundationAt(
		model,
		frame,
		"Foundation Anchor",
		V(2.38, 0.52, 1.62),
		V(0, 0.19, 0),
		stone,
		theme.stone
	)
	foundation.Transparency = 1
	Visuals.place(model, "rune", frame, {
		name = "Standing Rune Stone",
		color = porcelain:Lerp(theme.paint, 0.38),
		fallbackColor = theme.paint,
	})
	Visuals.place(model, "rune_inlay", frame, {
		name = "Rune Inscription",
		material = neon,
		color = theme.glow,
		fallbackShape = "None",
	})
end

function Relics.orb(model: Model, frame: CFrame, theme: Theme)
	local foundation = Geometry.foundationAt(
		model,
		frame,
		"Foundation Anchor",
		V(3.21, 0.59, 3.21),
		V(0, 0.25, 0),
		stone,
		theme.stone
	)
	foundation.Transparency = 1
	Visuals.place(model, "orb", frame, {
		name = "Orb Pedestal",
		color = porcelain:Lerp(theme.stone, 0.32),
		fallbackColor = theme.stone,
		fallbackShape = "CylinderY",
	})
	Visuals.place(model, "orb_inlay", frame, {
		name = "Orb Seat Engraving",
		material = neon,
		color = theme.glow,
		fallbackShape = "RingY",
	})
	local orb = Visuals.place(model, "orb_lens", frame, {
		name = "Suspended Orb",
		material = neon,
		color = theme.tip,
	})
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
	Visuals.place(model, "glyph", frame, {
		name = "Glyph Stone",
		color = porcelain:Lerp(theme.stone, 0.32),
		fallbackColor = theme.stone,
	})
	Visuals.place(model, "glyph_inlay", frame, {
		name = "Glyph Engraving",
		material = neon,
		color = theme.glow,
		fallbackShape = "None",
	})
end

return Relics
