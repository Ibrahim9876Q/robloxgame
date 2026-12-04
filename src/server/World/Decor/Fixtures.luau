--!strict

local CollectionService = game:GetService("CollectionService")

local Visuals = require(script.Parent.Parent.PropVisuals)
local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local Fixtures = {}
type Theme = Themes.Theme
local V = Vector3.new
local stone = Enum.Material.Slate
local metal = Enum.Material.Metal
local wood = Enum.Material.Wood
local neon = Enum.Material.Neon
local porcelain = Color3.fromRGB(247, 239, 226)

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

local function buriedFooting(
	model: Model,
	frame: CFrame,
	size: Vector3,
	position: Vector3,
	cylinder: boolean?
)
	local footing = Geometry.foundationAt(
		model,
		frame,
		"Foundation Anchor",
		size,
		position,
		stone,
		porcelain,
		if cylinder then CFrame.Angles(0, 0, math.pi / 2) else nil,
		if cylinder then Enum.PartType.Cylinder else nil
	)
	footing.Transparency = 1
end

function Fixtures.fence(model: Model, frame: CFrame, theme: Theme)
	for _, side in { -1, 1 } do
		buriedFooting(model, frame, V(0.55, 2.8, 0.65), V(side * 3.12, 1.27, 0))
	end
	Visuals.place(model, "fence", frame, {
		name = "Cut Timber Fence",
		color = porcelain:Lerp(theme.paint, 0.45),
		fallbackColor = theme.paint,
	})
end

function Fixtures.wall(model: Model, frame: CFrame, theme: Theme)
	buriedFooting(model, frame, V(7.4, 1.52, 1.42), V(0, 0.66, 0))
	Visuals.place(model, "wall", frame, {
		name = "Coursed Stone Wall",
		color = porcelain:Lerp(theme.stone, 0.35),
		fallbackColor = theme.stone,
	})
end

function Fixtures.stairs(model: Model, frame: CFrame, theme: Theme)
	Visuals.place(model, "stairs", frame, {
		name = "Carved Terrace Edging",
		color = porcelain:Lerp(theme.stone, 0.35),
		fallbackColor = theme.stone,
	})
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
	buriedFooting(model, frame, V(2.91, 2.47, 2.75), V(-0.56, 1.16, 0.06))
	buriedFooting(model, frame, V(1.71, 1.43, 1.68), V(1.61, 0.66, 0.41))
	Visuals.place(model, "crate", frame, {
		name = "Reinforced Cargo Cases",
		color = porcelain:Lerp(theme.paint, 0.36),
		fallbackColor = theme.paint,
	})
end

function Fixtures.barrels(model: Model, frame: CFrame, theme: Theme)
	for _, side in { -1, 1 } do
		local size = if side == -1 then 1 else 0.7
		buriedFooting(
			model,
			frame,
			V(2.52, 2.23, 2.23) * size,
			V(side * 1.08, 1.17 * size, side * 0.27),
			true
		)
	end
	Visuals.place(model, "barrels", frame, {
		name = "Cask Pair",
		color = porcelain:Lerp(theme.paint, 0.35),
		fallbackColor = theme.paint,
	})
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
