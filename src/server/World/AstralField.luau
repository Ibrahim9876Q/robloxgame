--!strict

local Workspace = game:GetService("Workspace")

local AstralScenery = require(script.Parent.AstralScenery)
local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local AstralField = {}
local AXIS = Vector3.new(0, 0, -360)
local STEP_COUNT = 38
local STEP_ANGLE = 0.145
local STEP_HEIGHT = 4
local STEP_RADIUS = 81

local function steppingStone(
	parent: Instance,
	top: Vector3,
	facing: Vector3,
	width: number,
	length: number,
	accent: Color3,
	index: number
)
	local frame = CFrame.lookAt(top, top + facing)
	Build.part(
		parent,
		"Floating Stair Tread",
		Vector3.new(width, 1.5, length),
		frame * CFrame.new(0, -0.75, 0),
		Enum.Material.Slate,
		Build.slate,
		true
	)
	Build.wedge(
		parent,
		"Floating Stair Undercut",
		Vector3.new(width * 0.78, 4.9, length * 0.74),
		frame * CFrame.new(0, -3.65, 0) * CFrame.Angles(0, 0, math.pi),
		Enum.Material.Basalt,
		Build.charcoal
	)
	Build.part(
		parent,
		"Astral Foothold Inlay",
		Vector3.new(width * 0.7, 0.12, 0.24),
		frame * CFrame.new(0, 0.06, -length / 2 + 0.6),
		Enum.Material.Neon,
		accent
	)
	if index % 4 == 0 then
		local side = if index % 8 == 0 then 1 else -1
		local edge = (frame * CFrame.new(side * (width / 2 - 0.7), -1.2, 0)).Position
		Props.shard(
			parent,
			edge,
			5.2,
			0.68,
			CFrame.Angles(math.pi + 0.38, index, 0.32),
			Enum.Material.Glacier,
			Build.bone
		)
		Props.shard(
			parent,
			edge,
			3,
			0.35,
			CFrame.Angles(math.pi + 0.46, index + 0.29, 0.57),
			Enum.Material.Neon,
			accent
		)
	end
end

function AstralField.build(ctx: Build.Context, atmosphere: Model)
	local parent = Build.folder(ctx.geometry, "Astral Field")
	local accent = Build.zone("astral_field").accent
	local center = AXIS + Vector3.new(0, 160, 0)
	local rng = Random.new(9842)
	Build.region(ctx, "astral_field", center + Vector3.new(0, 20, 0), Vector3.new(86, 55, 86))

	for index = 1, STEP_COUNT do
		local angle = index * STEP_ANGLE
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local tangent = Vector3.new(-radial.Z, 0, radial.X)
		local top = AXIS + radial * STEP_RADIUS + Vector3.new(0, index * STEP_HEIGHT, 0)
		steppingStone(parent, top, tangent, if index % 5 == 0 then 16 else 13.5, 8.9, accent, index)
	end

	local angle = STEP_COUNT * STEP_ANGLE
	local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
	for index = 1, 3 do
		local landing = AXIS
			+ radial * (81 - index * 12)
			+ Vector3.new(0, if index == 3 then 159.75 else 152 + index * 3.6, 0)
		steppingStone(parent, landing, -radial, 15.3, 10, accent, index + STEP_COUNT)
	end

	local voxels = Workspace.Terrain
	voxels:FillBall(center - Vector3.new(0, 28, 0), 24, Enum.Material.Basalt)
	voxels:FillBlock(
		CFrame.new(center - Vector3.new(0, 8.5, 0)),
		Vector3.new(68, 16, 68),
		Enum.Material.Slate
	)
	Masonry.deck(
		parent,
		"Astral Terrace",
		center - Vector3.new(0, 0.21, 0),
		73,
		73,
		1.4,
		Enum.Material.Slate,
		Build.charcoal
	)
	Masonry.field(ctx, parent, "astral_field", center, 60, accent)

	for index = 0, 15 do
		local azimuth = index * math.pi / 8
		local direction = Vector3.new(math.cos(azimuth), 0, math.sin(azimuth))
		local origin = center
			+ direction * rng:NextNumber(22, 33)
			- Vector3.new(0, rng:NextNumber(5, 11), 0)
		Props.shard(
			parent,
			origin,
			rng:NextNumber(14, 28),
			rng:NextNumber(3.15, 6),
			CFrame.Angles(math.pi + 0.37, azimuth, 0.29),
			Enum.Material.Slate,
			Build.slate
		)
		Props.shard(
			parent,
			origin + direction * 2.7,
			rng:NextNumber(6, 12),
			0.64,
			CFrame.Angles(math.pi + 0.36, azimuth + 0.22, 0.39),
			Enum.Material.Neon,
			accent
		)
	end

	for _, corner in { Vector3.new(-33, 0, -26), Vector3.new(-33, 0, 26), Vector3.new(32, 0, 26) } do
		local base = center + corner
		Props.crystalTree(parent, base, rng:NextNumber(10, 15), rng)
		Props.lantern(parent, base - corner.Unit * 4.8, accent, true)
		Props.rock(parent, base + Vector3.new(0, 0, 2), 1.1, rng)
	end
	local face = CFrame.lookAt(center + Vector3.new(0, 5.8, -33.5), center + Vector3.new(0, 5.8, 0))
	Build.sign(
		parent,
		"Astral Terrace Name",
		face,
		15,
		2.4,
		Build.zone("astral_field").name,
		accent
	)
	Props.pier(parent, face * CFrame.new(-8.1, -5.8, 0), 7.2, 1.3)
	Props.pier(parent, face * CFrame.new(8.1, -5.8, 0), 7.2, 1.3)
	AstralScenery.build(parent, atmosphere, center, accent)
end

return AstralField
