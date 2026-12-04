--!strict

local Build = require(script.Parent.Build)
local FieldPaving = require(script.Parent.FieldPaving)
local SurfaceArt = require(script.Parent.SurfaceArt)
local Surfaces = require(script.Parent.Surfaces)

local Masonry = {}

function Masonry.deck(
	parent: Instance,
	name: string,
	center: Vector3,
	width: number,
	length: number,
	depth: number,
	material: Enum.Material,
	color: Color3,
	auditName: string?
): Part
	local floor = Build.part(
		parent,
		name,
		Vector3.new(width, depth, length),
		CFrame.new(center - Vector3.new(0, depth / 2, 0)),
		material,
		color,
		true
	)
	Surfaces.reserve(floor, auditName)
	return floor
end

function Masonry.field(
	ctx: Build.Context,
	parent: Instance,
	id: string,
	center: Vector3,
	width: number,
	accent: Color3
)
	local pale = id == "pale_field"
	local foundation = Masonry.deck(
		parent,
		"Field Foundation",
		center,
		width + 0.3,
		width + 0.3,
		2.6,
		if pale then Enum.Material.Slate else Enum.Material.Concrete,
		if pale then Color3.fromRGB(11, 18, 32) else Build.ash,
		id
	)
	-- The lower apron bridges the voxel clearance at the field edge.
	local apron = Build.part(
		parent,
		"Field Apron",
		Vector3.new(width + 7.6, 3.8, width + 7.6),
		foundation.CFrame * CFrame.new(0, -0.89, 0),
		Enum.Material.Basalt,
		if pale then Color3.fromRGB(12, 18, 30) else Build.charcoal,
		true
	)
	local anchor = Build.anchor(
		ctx.fields,
		id,
		Vector3.new(width, 1, width),
		CFrame.new(center - Vector3.new(0, 0.5, 0))
	)
	anchor:SetAttribute("FieldId", id)
	FieldPaving.decorate(parent, id, center, width, accent)
	local fallback: { BasePart } = { foundation, apron }
	for _, detail in parent:GetChildren() do
		if
			detail:IsA("BasePart")
			and detail.Transparency < 1
			and (detail.Name == "Basalt Curb" or detail.Name == "Honed Plot Tile")
		then
			table.insert(fallback, detail)
		end
	end
	SurfaceArt.mount(parent, id, CFrame.new(center), nil, nil, fallback)
end

function Masonry.board(
	ctx: Build.Context,
	parent: Instance,
	name: string,
	base: Vector3,
	target: Vector3,
	accent: Color3
)
	local board = Build.board(ctx, name, base, target, accent)
	local floorFrame = board.CFrame * CFrame.new(0, -board.Size.Y / 2 - 0.96, 0)
	local width = board.Size.X
	local terrace = Build.part(
		parent,
		"Board Terrace",
		Vector3.new(width + 3.7, 1.25, 7.2),
		floorFrame * CFrame.new(0, -0.625, -1.0),
		Enum.Material.Slate,
		Build.slate,
		true
	)
	Surfaces.reserve(terrace)
	Build.part(
		parent,
		"Board Terrace Approach",
		Vector3.new(width + 2.9, 0.65, 3.4),
		floorFrame * CFrame.new(0, -0.33, -6.14),
		Enum.Material.Cobblestone,
		Build.charcoal,
		true
	)
end

function Masonry.circle(
	parent: Instance,
	center: Vector3,
	radius: number,
	accent: Color3,
	auditName: string?
)
	Build.part(
		parent,
		"Altar Court",
		Vector3.new(radius * 2 + 5.4, 1.9, radius * 2 + 5.4),
		CFrame.new(center - Vector3.yAxis * 1.3),
		Enum.Material.Cobblestone,
		Build.charcoal,
		true
	)
	Build.disc(
		parent,
		"Circular Footing",
		center - Vector3.new(0, 0.53, 0),
		radius + 1.6,
		1.06,
		Enum.Material.Basalt,
		Build.charcoal,
		true
	)
	local floor = Build.disc(
		parent,
		"Altar Surface",
		center - Vector3.new(0, 0.12, 0),
		radius,
		0.24,
		Enum.Material.Slate,
		Build.ash,
		true
	)
	Surfaces.reserve(floor, auditName, true)
	Build.ring(
		parent,
		"Altar Rim",
		center + Vector3.new(0, 0.05, 0),
		radius - 0.32,
		20,
		0.69,
		0.14,
		Enum.Material.Neon,
		accent
	)
	Build.ring(
		parent,
		"Altar Seal",
		center + Vector3.new(0, 0.06, 0),
		radius * 0.62,
		8,
		0.28,
		0.09,
		Enum.Material.Metal,
		Build.slate,
		math.pi / 8
	)
	Build.ring(
		parent,
		"Altar Seal",
		center + Vector3.new(0, 0.06, 0),
		radius * 0.4,
		4,
		0.33,
		0.1,
		Enum.Material.Neon,
		accent
	)

	for index = 0, 3 do
		local angle = (index + 0.5) * math.pi / 2
		local point = center
			+ Vector3.new(math.cos(angle) * (radius + 1), 1.45, math.sin(angle) * (radius + 1))
		local marker = Build.part(
			parent,
			"Altar Lantern",
			Vector3.new(0.54, 1.6, 0.54),
			CFrame.new(point) * CFrame.Angles(0, math.pi / 4, 0),
			Enum.Material.Neon,
			accent
		)
		Build.part(
			parent,
			"Lantern Socket",
			Vector3.new(1.2, 0.96, 1.2),
			CFrame.new(point - Vector3.yAxis),
			Enum.Material.Basalt,
			Build.slate
		)
		Build.pointLight(marker, accent, 18, 1.9)
	end
end

function Masonry.path(parent: Instance, from: Vector3, to: Vector3, width: number)
	local length = (to - from).Magnitude
	local frame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	local paving = Build.part(
		parent,
		"Paved Way",
		Vector3.new(width, 0.65, length),
		frame * CFrame.new(0, -0.325, 0),
		Enum.Material.Cobblestone,
		Build.ash,
		true
	)
	Surfaces.reserve(paving)
	Build.part(
		parent,
		"Road Bed",
		Vector3.new(width + 5.6, 1.9, length + 1.4),
		frame * CFrame.new(0, -1.2, 0),
		Enum.Material.Basalt,
		Build.slate,
		true
	)
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			"Road Edge",
			Vector3.new(1.1, 0.26, length),
			frame * CFrame.new(side * width / 2, 0.03, 0),
			Enum.Material.Slate,
			Build.slate
		)
	end

	local sections = math.floor(length / 4.7)
	for index = 1, sections - 1 do
		local offset = (index / sections - 0.5) * length
		Build.part(
			parent,
			"Paver Joint",
			Vector3.new(width - 0.7, 0.055, 0.12),
			frame * CFrame.new(0, 0.026, offset),
			Enum.Material.Basalt,
			Build.charcoal
		)
	end
end

function Masonry.edge(parent: Instance, from: Vector3, to: Vector3, low: number, high: number)
	local center = from:Lerp(to, 0.5)
	local level = (low + high) / 2
	local wall = Build.part(
		parent,
		"Cliff Boundary",
		Vector3.new(1.5, high - low, (to - from).Magnitude + 1.5),
		CFrame.lookAt(Vector3.new(center.X, level, center.Z), Vector3.new(to.X, level, to.Z)),
		Enum.Material.SmoothPlastic,
		Build.black,
		true
	)
	wall.Transparency = 1
	wall.CanQuery = false
	wall.CastShadow = false
end

return Masonry
