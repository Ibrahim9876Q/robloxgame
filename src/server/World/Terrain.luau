--!strict

local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Build)

local Terrain = {}
local voxels = Workspace.Terrain

local function shelf(
	x: number,
	z: number,
	width: number,
	length: number,
	top: number,
	depth: number,
	material: Enum.Material
)
	voxels:FillBlock(CFrame.new(x, top - depth / 2, z), Vector3.new(width, depth, length), material)
end

local function cliff(
	position: Vector3,
	width: number,
	height: number,
	length: number,
	heading: number
)
	voxels:FillBlock(
		CFrame.new(position) * CFrame.Angles(0, heading, 0),
		Vector3.new(width * 0.76, height * 0.68, length * 0.81),
		Enum.Material.Basalt
	)
	voxels:FillBall(
		position + Vector3.new(0, height * 0.14, 0),
		math.min(width, length) * 0.4,
		Enum.Material.Slate
	)
	voxels:FillWedge(
		CFrame.new(position + Vector3.new(0, height * 0.35, 0)) * CFrame.Angles(0, heading, 0),
		Vector3.new(width, height * 0.62, length),
		Enum.Material.Rock
	)
end

local function lake()
	local center = Vector3.new(-66, -7, -64)
	shelf(-68, -64, 72, 72, -2, 29, Enum.Material.Rock)
	voxels:FillBall(center, 27, Enum.Material.Air)
	for x = -20, 20, 4 do
		local halfLength = math.floor(math.sqrt(26 ^ 2 - (math.abs(x) + 2) ^ 2) / 4) * 4
		shelf(center.X + x, center.Z, 4, halfLength * 2, -3.6, 11, Enum.Material.Water)
	end
end

function Terrain.build()
	voxels:SetMaterialColor(Enum.Material.Basalt, Build.black)
	voxels:SetMaterialColor(Enum.Material.Slate, Build.slate)
	voxels:SetMaterialColor(Enum.Material.Rock, Build.charcoal)
	voxels:SetMaterialColor(Enum.Material.Asphalt, Color3.fromRGB(61, 66, 76))
	voxels:SetMaterialColor(Enum.Material.Glacier, Build.bone)
	voxels:SetMaterialColor(Enum.Material.Snow, Build.white)
	voxels.WaterColor = Color3.fromRGB(19, 21, 32)
	voxels.WaterReflectance = 0.32
	voxels.WaterTransparency = 0.29
	voxels.WaterWaveSize = 0.16
	voxels.WaterWaveSpeed = 5

	shelf(0, 4, 212, 204, 0, 30, Enum.Material.Basalt)
	shelf(0, 4, 174, 170, 0, 8, Enum.Material.Slate)
	shelf(0, -125, 46, 66, 0, 24, Enum.Material.Asphalt)
	shelf(-126, 0, 68, 46, 0, 24, Enum.Material.Asphalt)
	shelf(0, 134, 48, 66, 0, 24, Enum.Material.Asphalt)
	shelf(0, -204, 132, 116, 0, 34, Enum.Material.Basalt)
	shelf(0, -205, 110, 96, 0, 8, Enum.Material.Slate)
	shelf(-208, 0, 116, 132, 0, 34, Enum.Material.Basalt)
	shelf(-205, 0, 94, 108, 0, 8, Enum.Material.Slate)
	shelf(0, 217, 132, 120, 0, 34, Enum.Material.Basalt)
	shelf(0, 214, 112, 86, 0, 8, Enum.Material.Slate)
	shelf(222, 0, 96, 128, 24, 65, Enum.Material.Basalt)
	shelf(220, 0, 92, 108, 24, 10, Enum.Material.Slate)
	voxels:FillBlock(CFrame.new(137, -19, 0), Vector3.new(80, 35, 46), Enum.Material.Basalt)
	voxels:FillWedge(
		CFrame.new(137, 10, 0) * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(40, 24, 78),
		Enum.Material.Slate
	)

	lake()

	-- The crossing north of the Sanctum hangs above empty space.
	voxels:FillBall(Vector3.new(0, -22, -360), 37, Enum.Material.Basalt)
	shelf(0, -365, 106, 98, -0.2, 13, Enum.Material.Basalt)
	shelf(0, -355, 86, 72, -0.1, 11, Enum.Material.Slate)
	for _, offset in
		{
			Vector3.new(-38, -18, -27),
			Vector3.new(43, -15, 23),
			Vector3.new(-23, -23, 22),
			Vector3.new(27, -28, -30),
		}
	do
		voxels:FillBall(Vector3.new(0, 0, -360) + offset, 16, Enum.Material.Rock)
	end

	local rng = Random.new(814)
	for _, position in
		{
			Vector3.new(-212, 10, -89),
			Vector3.new(-257, 10, 43),
			Vector3.new(-268, 14, -53),
			Vector3.new(58, 11, -228),
			Vector3.new(-66, 6, -233),
			Vector3.new(-68, 7, -196),
			Vector3.new(272, 25, -43),
			Vector3.new(274, 24, 31),
			Vector3.new(228, 25, 64),
			Vector3.new(-58, 5, 255),
			Vector3.new(40, 6, 273),
			Vector3.new(66, 8, 238),
		}
	do
		cliff(
			position,
			rng:NextNumber(22, 43),
			rng:NextNumber(27, 55),
			rng:NextNumber(23, 46),
			rng:NextNumber(0, 2 * math.pi)
		)
	end

	-- Deep facets hold the mainland's silhouette in the open space between bridges.
	for _, base in
		{
			Vector3.new(-68, -31, 59),
			Vector3.new(66, -35, 68),
			Vector3.new(-77, -33, -61),
			Vector3.new(79, -39, -67),
			Vector3.new(-191, -39, 8),
			Vector3.new(222, -43, 11),
			Vector3.new(11, -39, 212),
			Vector3.new(5, -41, -211),
		}
	do
		cliff(
			base,
			rng:NextNumber(39, 69),
			rng:NextNumber(30, 46),
			rng:NextNumber(40, 63),
			rng:NextNumber(0, math.pi)
		)
	end

	for index = 0, 7 do
		local angle = index * math.pi / 4
		voxels:FillBall(
			Vector3.new(-66 + math.cos(angle) * 31, -4, -64 + math.sin(angle) * 31),
			6,
			if index % 3 == 0 then Enum.Material.Glacier else Enum.Material.Slate
		)
	end
end

return Terrain
