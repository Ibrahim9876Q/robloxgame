--!strict

local Build = require(script.Parent.Build)

local Masonry = {}

function Masonry.deck(
	parent: Instance,
	name: string,
	center: Vector3,
	width: number,
	length: number,
	depth: number,
	material: Enum.Material,
	color: Color3
): Part
	return Build.part(
		parent,
		name,
		Vector3.new(width, depth, length),
		CFrame.new(center - Vector3.new(0, depth / 2, 0)),
		material,
		color,
		true
	)
end

local function octagonalPaving(parent: Instance, center: Vector3, width: number)
	local radius = width / 2
	local bevel = radius * (2 - math.sqrt(2))
	local inset = width - bevel * 2
	local thickness = 0.1
	local level = center + Vector3.new(0, 0.015 - thickness / 2, 0)
	Build.part(
		parent,
		"Octagonal Paving",
		Vector3.new(width, thickness, inset),
		CFrame.new(level),
		Enum.Material.Slate,
		Build.charcoal
	)
	for _, zSign in { -1, 1 } do
		local z = zSign * (radius - bevel / 2)
		Build.part(
			parent,
			"Octagonal Paving",
			Vector3.new(inset, thickness, bevel),
			CFrame.new(level + Vector3.new(0, 0, z)),
			Enum.Material.Slate,
			Build.charcoal
		)
		for _, xSign in { -1, 1 } do
			local x = xSign * (radius - bevel / 2)
			-- A sideways wedge cuts the outer corner away.
			local up = if xSign == zSign then Vector3.xAxis * xSign else Vector3.zAxis * zSign
			local frame = CFrame.fromMatrix(level + Vector3.new(x, 0, z), Vector3.yAxis, up)
			Build.wedge(
				parent,
				"Chamfered Paving",
				Vector3.new(thickness, bevel, bevel),
				frame,
				Enum.Material.Slate,
				Build.charcoal
			)
		end
	end
end

function Masonry.field(
	ctx: Build.Context,
	parent: Instance,
	id: string,
	center: Vector3,
	width: number,
	accent: Color3
)
	local radius = width / 2
	Masonry.deck(
		parent,
		"Field Foundation",
		center,
		width,
		width,
		1.5,
		Enum.Material.Basalt,
		Build.black
	)
	octagonalPaving(parent, center, width - 1.3)
	local anchor = Build.anchor(
		ctx.fields,
		id,
		Vector3.new(width, 1, width),
		CFrame.new(center - Vector3.new(0, 0.5, 0))
	)
	anchor:SetAttribute("FieldId", id)

	-- An octagon fits inside the full square spawn surface, including its playable corners.
	local octagon = (radius - 0.7) / math.cos(math.pi / 8)
	local phase = math.pi / 8
	Build.ring(
		parent,
		"Chamfered Curb",
		center + Vector3.new(0, 0.1, 0),
		octagon,
		8,
		1.7,
		0.7,
		Enum.Material.Basalt,
		Build.black,
		phase
	)
	Build.ring(
		parent,
		"Raised Field Inlay",
		center + Vector3.new(0, 0.47, 0),
		octagon - 0.28,
		8,
		0.24,
		0.13,
		Enum.Material.Neon,
		accent,
		phase
	)
	Build.ring(
		parent,
		"Inner Inlay",
		center + Vector3.new(0, 0.035, 0),
		octagon - 2.9,
		8,
		0.38,
		0.07,
		Enum.Material.Metal,
		Build.ash,
		phase
	)
	Build.ring(
		parent,
		"Compass Rose",
		center + Vector3.new(0, 0.045, 0),
		radius * 0.29,
		8,
		0.32,
		0.08,
		Enum.Material.Marble,
		Build.ash,
		phase
	)
	Build.ring(
		parent,
		"Compass Heart",
		center + Vector3.new(0, 0.05, 0),
		3.4,
		4,
		0.24,
		0.1,
		Enum.Material.Neon,
		accent
	)
	for index = 0, 7 do
		local angle = index * math.pi / 4
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local level = center + Vector3.new(0, 0.045, 0)
		local tip = level + radial * radius * (if index % 2 == 0 then 0.79 else 0.64)
		Build.stroke(
			parent,
			"Meridian",
			level + radial * 4.3,
			tip,
			0.23,
			0.07,
			Enum.Material.Metal,
			Build.ash
		)
		local marker = CFrame.lookAt(tip, tip + radial)
		Build.part(
			parent,
			"Compass Mark",
			Vector3.new(0.7, 0.11, 2.2),
			marker,
			Enum.Material.Neon,
			accent
		)
	end
end

function Masonry.circle(parent: Instance, center: Vector3, radius: number, accent: Color3)
	Build.disc(
		parent,
		"Circular Footing",
		center - Vector3.new(0, 0.37, 0),
		radius + 1.1,
		0.74,
		Enum.Material.Basalt,
		Build.black,
		true
	)
	Build.disc(
		parent,
		"Altar Surface",
		center - Vector3.new(0, 0.12, 0),
		radius,
		0.24,
		Enum.Material.Slate,
		Build.slate,
		true
	)
	Build.ring(
		parent,
		"Altar Rim",
		center + Vector3.new(0, 0.05, 0),
		radius - 0.25,
		32,
		0.26,
		0.1,
		Enum.Material.Neon,
		accent
	)
	Build.ring(
		parent,
		"Altar Seal",
		center + Vector3.new(0, 0.06, 0),
		radius * 0.62,
		8,
		0.23,
		0.09,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 8
	)
	Build.ring(
		parent,
		"Altar Seal",
		center + Vector3.new(0, 0.06, 0),
		radius * 0.4,
		4,
		0.17,
		0.08,
		Enum.Material.Neon,
		accent
	)
end

function Masonry.path(parent: Instance, from: Vector3, to: Vector3, width: number)
	local length = (to - from).Magnitude
	local frame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	Build.part(
		parent,
		"Paved Way",
		Vector3.new(width, 0.65, length),
		frame * CFrame.new(0, -0.325, 0),
		Enum.Material.Slate,
		Build.charcoal,
		true
	)
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			"Road Edge",
			Vector3.new(0.72, 0.28, length),
			frame * CFrame.new(side * width / 2, 0.03, 0),
			Enum.Material.Basalt,
			Build.ash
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
			Build.black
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
