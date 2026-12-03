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
	voxels:SetMaterialColor(Enum.Material.Asphalt, Color3.fromRGB(39, 40, 45))
	voxels:SetMaterialColor(Enum.Material.Glacier, Build.bone)
	voxels:SetMaterialColor(Enum.Material.Snow, Build.white)
	voxels.WaterColor = Color3.fromRGB(19, 21, 32)
	voxels.WaterReflectance = 0.32
	voxels.WaterTransparency = 0.29
	voxels.WaterWaveSize = 0.16
	voxels.WaterWaveSpeed = 5

	shelf(0, 4, 160, 168, 0, 28, Enum.Material.Basalt)
	shelf(0, 4, 132, 143, 0, 8, Enum.Material.Slate)
	shelf(0, -104, 36, 56, 0, 24, Enum.Material.Asphalt)
	shelf(-104, 0, 56, 36, 0, 24, Enum.Material.Asphalt)
	shelf(0, 112, 42, 56, 0, 24, Enum.Material.Asphalt)
	shelf(0, -182, 132, 116, 0, 34, Enum.Material.Basalt)
	shelf(0, -183, 94, 96, 0, 8, Enum.Material.Slate)
	shelf(-182, 0, 116, 132, 0, 34, Enum.Material.Basalt)
	shelf(-179, 0, 82, 96, 0, 8, Enum.Material.Slate)
	shelf(0, 191, 132, 120, 0, 34, Enum.Material.Basalt)
	shelf(0, 188, 104, 80, 0, 8, Enum.Material.Slate)
	shelf(198, 0, 96, 128, 24, 65, Enum.Material.Basalt)
	shelf(196, 0, 84, 98, 24, 10, Enum.Material.Slate)
	voxels:FillBlock(CFrame.new(115, -19, 0), Vector3.new(76, 35, 36), Enum.Material.Basalt)
	voxels:FillWedge(
		CFrame.new(117, 10, 0) * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(30, 24, 72),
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
			Vector3.new(-126, 6, -117),
			Vector3.new(-185, 10, -95),
			Vector3.new(-231, 10, 43),
			Vector3.new(-242, 14, -53),
			Vector3.new(-174, 6, 91),
			Vector3.new(-99, 6, 49),
			Vector3.new(93, 10, -52),
			Vector3.new(123, 12, -73),
			Vector3.new(76, 10, -141),
			Vector3.new(61, 11, -203),
			Vector3.new(-66, 6, -211),
			Vector3.new(-87, 8, -163),
			Vector3.new(253, 27, -49),
			Vector3.new(250, 23, 37),
			Vector3.new(204, 25, 69),
			Vector3.new(55, 6, 118),
			Vector3.new(-65, 4, 126),
			Vector3.new(-58, 5, 228),
			Vector3.new(40, 6, 249),
			Vector3.new(84, 10, 208),
			Vector3.new(-76, 4, 81),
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

	-- Distant ridge teeth provide a silhouette beyond the walks and remain below the sky ribbons.
	for index = 0, 17 do
		local angle = index * math.pi / 9
		local radius = rng:NextNumber(322, 438)
		local position = Vector3.new(math.cos(angle) * radius, -42, math.sin(angle) * radius - 36)
		cliff(
			position,
			rng:NextNumber(45, 82),
			rng:NextNumber(88, 150),
			rng:NextNumber(37, 71),
			angle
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
