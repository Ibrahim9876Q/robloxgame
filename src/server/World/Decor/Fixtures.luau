--!strict

local CollectionService = game:GetService("CollectionService")

local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local Fixtures = {}
type Theme = Themes.Theme
local V = Vector3.new
local stone = Enum.Material.Slate
local metal = Enum.Material.Metal
local wood = Enum.Material.Wood
local neon = Enum.Material.Neon
local white = Color3.fromRGB(247, 239, 226)

local part = Geometry.partAt

function Fixtures.lantern(model: Model, frame: CFrame, theme: Theme)
	local post = if theme.canopy == "blossom" or theme.canopy == "fan" then wood else stone
	local rotation = CFrame.Angles(0, math.pi / 4, 0)
	Geometry.foundationAt(
		model,
		frame,
		"Stone Foot",
		V(2.05, 0.48, 2.05),
		V(0, 0.18, 0),
		stone,
		theme.stone,
		rotation
	)
	part(model, frame, "Lamp Post", V(0.78, 4.08, 0.78), V(0, 2.21, 0), post, theme.paint, rotation)
	local lamp = part(
		model,
		frame,
		"Lantern Glass",
		V(1.22, 1.32, 1.22),
		V(0, 4.72, 0),
		neon,
		theme.glow,
		rotation
	)
	CollectionService:AddTag(lamp, "FxLantern")
	part(
		model,
		frame,
		"Gabled Hood",
		V(2.28, 0.69, 1.8),
		V(0, 5.68, 0),
		post,
		theme.paint,
		rotation,
		Enum.PartType.Wedge
	)
end

local function stoneGate(model: Model, frame: CFrame, theme: Theme)
	for _, side in { -1, 1 } do
		local x = side * 7.25
		Geometry.foundationAt(
			model,
			frame,
			"Pier Foot",
			V(2.6, 0.7, 3.05),
			V(x, 0.32, 0),
			stone,
			theme.paint
		)
		part(model, frame, "Stone Jamb", V(1.53, 7.75, 1.85), V(x, 4.12, 0), stone, theme.stone)
		part(
			model,
			frame,
			"Angled Shoulder",
			V(4.39, 1.45, 1.85),
			V(side * 5.76, 9.15, 0),
			stone,
			theme.stone,
			CFrame.Angles(0, 0, -side * 0.58)
		)
		part(model, frame, "Pier Inlay", V(0.16, 4.5, 0.13), V(x, 5.03, -0.95), neon, theme.glow)
	end
	part(model, frame, "Stone Lintel", V(8.55, 1.24, 1.91), V(0, 10.23, 0), stone, theme.stone)
	part(
		model,
		frame,
		"Gate Keystone",
		V(1.12, 1.12, 0.24),
		V(0, 10.33, -1.09),
		neon,
		theme.glow,
		CFrame.Angles(0, 0, math.pi / 4)
	)
end

function Fixtures.gate(model: Model, frame: CFrame, theme: Theme)
	if theme.canopy == "crystal" or theme.canopy == "spire" then
		stoneGate(model, frame, theme)
		return
	end
	for _, side in { -1, 1 } do
		local x = side * 7.25
		Geometry.foundationAt(
			model,
			frame,
			"Gate Foot",
			V(2.45, 0.81, 3.05),
			V(x, 0.36, 0),
			stone,
			theme.stone
		)
		local a = frame:PointToWorldSpace(V(x, 0.45, 0))
		local b = frame:PointToWorldSpace(V(x - side * 0.49, 10.48, 0))
		Geometry.stroke(model, "Slanted Post", a, b, 1.31, 1.31, wood, theme.paint, true)
		part(
			model,
			frame,
			"Swept Roof End",
			V(3.25, 0.58, 1.6),
			V(side * 8.1, 10.57, 0),
			wood,
			theme.paint,
			CFrame.Angles(0, 0, side * 0.25)
		)
	end
	part(model, frame, "Main Lintel", V(17.7, 0.89, 1.65), V(0, 10.4, 0), wood, theme.paint)
	part(model, frame, "Crossbar", V(15.85, 0.57, 1.26), V(0, 8.55, 0), wood, theme.paint)
	part(
		model,
		frame,
		"Gate Insignia",
		V(1.06, 1.06, 0.42),
		V(0, 9.43, -0.69),
		neon,
		theme.glow,
		CFrame.Angles(0, 0, math.pi / 4)
	)
	part(model, frame, "Roof Inlay", V(12.4, 0.17, 0.17), V(0, 10.43, -0.85), neon, theme.tip)
end

function Fixtures.fence(model: Model, frame: CFrame, theme: Theme)
	for _, side in { -1, 1 } do
		Geometry.foundationAt(
			model,
			frame,
			"Rail Post",
			V(0.55, 2.8, 0.65),
			V(side * 3.12, 1.27, 0),
			wood,
			theme.paint
		)
	end
	for _, height in { 1.05, 2.15 } do
		part(model, frame, "Wooden Rail", V(7.22, 0.29, 0.35), V(0, height, 0), wood, theme.paint)
	end
end

function Fixtures.wall(model: Model, frame: CFrame, theme: Theme)
	Geometry.foundationAt(
		model,
		frame,
		"Wall Base",
		V(7.4, 1.52, 1.42),
		V(0, 0.66, 0),
		stone,
		theme.stone
	)
	part(
		model,
		frame,
		"Stone Coping",
		V(7.68, 0.38, 1.7),
		V(0, 1.48, 0),
		stone,
		theme.stone:Lerp(white, 0.27)
	)
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Buttress",
			V(0.84, 1.99, 1.91),
			V(side * 3.1, 0.89, 0),
			stone,
			theme.paint
		)
	end
	part(model, frame, "Coping Inlay", V(4.95, 0.10, 0.12), V(0, 1.5, -0.89), neon, theme.glow)
end

function Fixtures.stairs(model: Model, frame: CFrame, theme: Theme)
	for index = 1, 3 do
		part(
			model,
			frame,
			"Terrace Edging",
			V(5.65, index * 0.32 + 0.2, 1.22),
			V(0, index * 0.16 - 0.1, index * 1.2 - 2.35),
			stone,
			theme.stone:Lerp(white, 0.05 + index * 0.05)
		)
	end
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Stair Cheek",
			V(0.45, 0.72, 3.76),
			V(side * 2.91, 0.31, 0),
			stone,
			theme.paint
		)
	end
end

function Fixtures.bench(model: Model, frame: CFrame, theme: Theme)
	part(model, frame, "Seat", V(5.4, 0.3, 1.76), V(0, 1.36, 0), wood, theme.paint)
	part(
		model,
		frame,
		"Backrest",
		V(5.43, 1.23, 0.32),
		V(0, 1.95, 0.76),
		wood,
		theme.paint,
		CFrame.Angles(math.rad(10), 0, 0)
	)
	for _, side in { -1, 1 } do
		Geometry.foundationAt(
			model,
			frame,
			"Bench Leg",
			V(0.63, 1.36, 1.58),
			V(side * 1.9, 0.59, 0),
			stone,
			theme.stone
		)
	end
end

function Fixtures.crate(model: Model, frame: CFrame, theme: Theme)
	local color = theme.bark:Lerp(theme.paint, 0.47)
	Geometry.foundationAt(
		model,
		frame,
		"Cargo Box",
		V(2.91, 2.47, 2.75),
		V(-0.56, 1.16, 0.06),
		wood,
		color
	)
	part(model, frame, "Box Lid", V(3.01, 0.26, 2.91), V(-0.56, 2.45, 0.06), wood, theme.paint)
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Cargo Strap",
			V(0.21, 2.22, 0.16),
			V(-0.56 + side * 1.02, 1.25, -1.34),
			metal,
			theme.stone
		)
	end
	Geometry.foundationAt(
		model,
		frame,
		"Supply Case",
		V(1.71, 1.43, 1.68),
		V(1.61, 0.66, 0.41),
		wood,
		color,
		CFrame.Angles(0, -0.22, 0)
	)
end

function Fixtures.barrels(model: Model, frame: CFrame, theme: Theme)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	for _, side in { -1, 1 } do
		local size = if side == -1 then 1 else 0.7
		local center = V(side * 1.08, 1.17 * size, side * 0.27)
		Geometry.foundationAt(
			model,
			frame,
			"Cask",
			V(2.52, 2.23, 2.23) * size,
			center,
			wood,
			theme.bark:Lerp(theme.paint, 0.4),
			upright,
			Enum.PartType.Cylinder
		)
		for _, band in { -1, 1 } do
			part(
				model,
				frame,
				"Cask Hoop",
				V(0.16, 2.31, 2.31) * size,
				center + V(0, band * 0.76 * size, 0),
				metal,
				theme.stone,
				upright,
				Enum.PartType.Cylinder
			)
		end
	end
end

function Fixtures.banner(model: Model, frame: CFrame, theme: Theme)
	Geometry.foundationAt(
		model,
		frame,
		"Mast Foot",
		V(1.28, 0.52, 1.28),
		V(-0.99, 0.21, 0),
		stone,
		theme.stone
	)
	part(model, frame, "Mast", V(0.28, 7.4, 0.28), V(-0.99, 3.62, 0), metal, theme.stone)
	part(
		model,
		frame,
		"Banner Crosspiece",
		V(3.98, 0.27, 0.27),
		V(0.21, 7.19, 0),
		metal,
		theme.stone
	)
	part(
		model,
		frame,
		"Finial",
		V(0.47, 0.47, 0.47),
		V(-0.99, 7.49, 0),
		neon,
		theme.glow,
		CFrame.Angles(0, 0, math.pi / 4)
	)
	local cloth = part(
		model,
		frame,
		"Festival Standard",
		V(2.59, 3.46, 0.09),
		V(0.65, 5.45, 0),
		Enum.Material.Fabric,
		theme.paint
	)
	cloth.PivotOffset = CFrame.new(0, cloth.Size.Y / 2, 0)
	CollectionService:AddTag(cloth, "DecorBanner")
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new("SurfaceGui")
		surface.Face, surface.CanvasSize = face, Vector2.new(150, 200)
		surface.LightInfluence, surface.MaxDistance = 0.55, 140
		surface.Parent = cloth
		local motif = Instance.new("Frame")
		motif.AnchorPoint, motif.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.43)
		motif.Size, motif.Rotation = UDim2.fromOffset(45, 45), 45
		motif.BorderSizePixel, motif.BackgroundColor3 = 0, theme.tip
		motif.Parent = surface
		local stripe = Instance.new("Frame")
		stripe.Position, stripe.Size = UDim2.fromScale(0, 0.86), UDim2.fromScale(1, 0.085)
		stripe.BorderSizePixel, stripe.BackgroundColor3 = 0, theme.leaf
		stripe.Parent = surface
	end
end

return Fixtures
