--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)

local Solar = {}
local GOLD = Color3.fromRGB(253, 191, 87)
local WHITE_GOLD = Color3.fromRGB(255, 229, 153)

local function mirror(island: Ground.Island, foot: Vector3, focus: Vector3, index: number)
	local parent = island.geometry
	Build.disc(
		parent,
		"Mirror Footing",
		foot + Vector3.yAxis * 0.22,
		3.8,
		0.44,
		Enum.Material.Basalt,
		island.stone,
		true
	)
	Build.disc(
		parent,
		"Mirror Bearing",
		foot + Vector3.yAxis * 1.8,
		1.32,
		3.3,
		Enum.Material.Metal,
		GOLD
	)
	local model = Build.model(parent, "Heliostat" .. index, Enum.ModelStreamingMode.Atomic)
	local axle = foot + Vector3.yAxis * (4.3 + index % 3)
	local pose = CFrame.lookAt(axle, focus + Vector3.yAxis * 9)
	local back = Build.part(
		model,
		"Mirror Chassis",
		Vector3.new(8.4, 6.5, 0.5),
		pose,
		Enum.Material.Metal,
		Color3.fromRGB(121, 79, 54)
	)
	model.PrimaryPart = back
	for column = -1, 1 do
		local plate = Build.part(
			model,
			"Reflector",
			Vector3.new(2.56, 5.76, 0.25),
			pose * CFrame.new(column * 2.68, 0, -0.31) * CFrame.Angles(0, column * 0.05, 0),
			Enum.Material.Metal,
			WHITE_GOLD
		)
		plate.Reflectance = 0.38
	end
	for _, y in { -3.0, 3.0 } do
		Build.part(
			model,
			"Mirror Inlay",
			Vector3.new(7.9, 0.16, 0.1),
			pose * CFrame.new(0, y, -0.49),
			Enum.Material.Neon,
			GOLD
		)
	end
	model:SetAttribute("MirrorIndex", index)
	model:SetAttribute("FocusPosition", focus)
	CollectionService:AddTag(model, "FxMirror")
end

local function horizonSun(island: Ground.Island)
	local at = Ground.at(island, -54, 53, -275)
	local normal = (island.frame.Position - at).Unit
	local frame = CFrame.lookAt(at, at + normal) * CFrame.Angles(0, math.pi / 2, 0)
	for index, radius in { 70, 61, 55 } do
		local part = Build.part(
			island.geometry,
			"Solar Limb",
			Vector3.new(0.7, radius * 2, radius * 2),
			frame + normal * index * 1.4,
			Enum.Material.Neon,
			if index == 1 then island.accent elseif index == 2 then GOLD else WHITE_GOLD
		)
		part.Shape = Enum.PartType.Cylinder
		part.Transparency = if index == 1 then 0.76 elseif index == 2 then 0.34 else 0
	end
end

function Solar.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local focus = Ground.at(island, -48, 0, -13)
	Build.disc(
		island.geometry,
		"Collector Court",
		focus - Vector3.yAxis * 0.35,
		34,
		0.74,
		Enum.Material.Metal,
		Color3.fromRGB(77, 57, 64),
		true
	)
	Ground.activityRing(island, "Collector Outline", focus, 33.3)
	local pad = Ground.pad(ctx, island, "SolarFocus", focus, 8, WHITE_GOLD)
	local shaft = Build.disc(
		island.geometry,
		"Focused Sunlight",
		pad.Position + Vector3.yAxis * 9,
		4.65,
		18,
		Enum.Material.Neon,
		WHITE_GOLD
	)
	shaft.Transparency = 0.89
	Build.pointLight(pad, WHITE_GOLD, 25, 1.65)
	for index = 1, 8 do
		local angle = (index / 8) * 2 * math.pi + math.pi / 8
		local radial =
			island.frame:VectorToWorldSpace(Vector3.new(math.cos(angle), 0, math.sin(angle)))
		mirror(island, focus + radial * 27, focus, index)
		Build.stroke(
			island.geometry,
			"Collector Circuit",
			focus + radial * 10 + Vector3.yAxis * 0.075,
			focus + radial * 24 + Vector3.yAxis * 0.075,
			0.28,
			0.09,
			Enum.Material.Neon,
			GOLD
		)
	end
	horizonSun(island)
end

return Solar
