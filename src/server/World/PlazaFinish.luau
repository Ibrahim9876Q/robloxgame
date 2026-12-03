--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local ModelKit = require(script.Parent.ModelKit)
local Props = require(script.Parent.Props)

local PlazaFinish = {}
local WARM_LAMP = Color3.fromRGB(255, 220, 174)

local function dressDirectory(panel: Part, color: Color3, stone: Color3)
	panel.Material = Enum.Material.SmoothPlastic
	panel.Color = Color3.fromRGB(34, 42, 60):Lerp(stone, 0.23)
	Build.part(
		panel,
		"Directory Backplate",
		panel.Size + Vector3.new(1.2, 0.74, -0.19),
		panel.CFrame * CFrame.new(0, 0, 0.54),
		Enum.Material.Metal,
		stone:Lerp(color, 0.2)
	)
	local wash = Build.part(
		panel,
		"Directory Light Bar",
		Vector3.new(panel.Size.X - 2, 0.19, 0.16),
		panel.CFrame * CFrame.new(0, panel.Size.Y / 2 - 0.35, -0.56),
		Enum.Material.Neon,
		color:Lerp(Build.white, 0.46)
	)
	local light = Instance.new("SurfaceLight")
	light.Name = "Directory Wash"
	light.Face = Enum.NormalId.Bottom
	light.Color = color:Lerp(Build.white, 0.62)
	light.Range = 19
	light.Angle = 130
	light.Brightness = 1.18
	light.Shadows = false
	light.Parent = wash
end

local function placeStone(
	parent: Instance,
	name: string,
	pose: CFrame,
	scale: number,
	island: Ground.Island
)
	local model = ModelKit.place(name, pose, scale)
	if model then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Material ~= Enum.Material.Neon then
				part.Color = part.Color:Lerp(island.stone, 0.36)
			end
		end
		model.Parent = parent
	else
		Ground.crystal(island, pose.Position, 3.6 * scale, 1.7 * scale, pose.Rotation)
	end
end

local function flank(island: Ground.Island, side: number)
	local frame = island.frame
	local parent = island.geometry
	local color = island.accent
	local stone = island.stone
	local base = frame * Vector3.new(side * 23.8, 0, 26)
	Build.disc(
		parent,
		"Display Terrace",
		base - Vector3.yAxis * 0.03,
		7.8,
		0.34,
		Enum.Material.Slate,
		stone:Lerp(Build.bone, 0.15)
	)
	Build.disc(
		parent,
		"Terrace Inlay",
		base + Vector3.yAxis * 0.15,
		7.2,
		0.05,
		Enum.Material.Neon,
		color
	)
	Build.disc(
		parent,
		"Terrace Stonework",
		base + Vector3.yAxis * 0.19,
		6.85,
		0.08,
		Enum.Material.Limestone,
		stone
	)

	local cliff = frame * CFrame.new(side * 31, 0.05, 34) * CFrame.Angles(0, side * 0.68, 0)
	local rock = frame * CFrame.new(side * 26, 0.22, 25) * CFrame.Angles(0, side * -0.41, 0)
	placeStone(parent, "Cliff", cliff, if side < 0 then 0.92 else 0.72, island)
	placeStone(parent, "Rock", rock, 0.71, island)
	local crystalFoot = frame * CFrame.new(side * 24, 0.24, 21)
	local cluster = ModelKit.place("CrystalCluster", crystalFoot, if side < 0 then 1.16 else 1.53)
	if cluster then
		ModelKit.tint(cluster, color:Lerp(Build.white, 0.32), color)
		cluster.Parent = parent
	else
		Ground.crystal(island, crystalFoot.Position, 5.3, 1.7, crystalFoot.Rotation)
	end

	local bannerFoot = frame * CFrame.new(side * 17.9, 0, 32)
	local banner = ModelKit.place("Banner", bannerFoot)
	if banner then
		ModelKit.tint(banner, color, stone)
		banner.Parent = parent
	else
		Build.part(
			parent,
			"Directory Pennant",
			Vector3.new(2.9, 5.2, 0.16),
			bannerFoot * CFrame.new(0, 5.2, 0),
			Enum.Material.Fabric,
			color:Lerp(stone, 0.44)
		)
	end
	Props.lantern(parent, frame * Vector3.new(side * 15.8, 0, 23), WARM_LAMP, true)

	local seat = ModelKit.place(
		"Bench",
		frame * CFrame.new(side * 29.5, 0, 15.5) * CFrame.Angles(0, side * -0.7, 0)
	)
	if seat then
		seat.Parent = parent
	end
end

function PlazaFinish.build(island: Ground.Island, directory: Part)
	local parent = island.geometry
	local color = island.accent
	dressDirectory(directory, color, island.stone)

	-- Recess the continuous rim below the bridge decks so its light reads in profile.
	Build.disc(
		parent,
		"Arrival Edge Rim",
		island.frame.Position - Vector3.yAxis * 0.44,
		island.radius + 0.17,
		0.30,
		Enum.Material.Neon,
		color:Lerp(island.stone, 0.3)
	)
	for _, side in { -1, 1 } do
		flank(island, side)
		for _, offset in { -1, 1 } do
			Build.stroke(
				parent,
				"Arrival Compass Inlay",
				Ground.at(island, side * 2.05, 0.17, offset * 10),
				Ground.at(island, side * 8.8, 0.17, offset * 21.5),
				0.17,
				0.07,
				Enum.Material.Neon,
				color:Lerp(Build.white, 0.26)
			)
			Build.stroke(
				parent,
				"Arrival Route Inlay",
				Ground.at(island, side * 9.2, 0.09, offset * 27),
				Ground.at(island, side * 12.8, 0.09, offset * 42),
				0.16,
				0.07,
				Enum.Material.Neon,
				color
			)
		end
	end
end

return PlazaFinish
