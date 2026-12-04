--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Visuals = require(script.Parent.PropVisuals)

local Solar = {}
local GOLD = Color3.fromRGB(253, 191, 87)
local WHITE_GOLD = Color3.fromRGB(255, 229, 153)

local function mirror(island: Ground.Island, foot: Vector3, focus: Vector3, index: number)
	local parent = island.geometry
	local base = Build.disc(
		parent,
		"Mirror Footing",
		foot + Vector3.yAxis * 0.22,
		3.8,
		0.44,
		Enum.Material.Basalt,
		island.stone,
		true
	)
	Visuals.walkSurface(base, "heliostat_foot", CFrame.new(foot))
	local model = Build.model(parent, "Heliostat" .. index, Enum.ModelStreamingMode.Atomic)
	local axle = foot + Vector3.yAxis * (4.3 + index % 3)
	local pose = CFrame.lookAt(axle, focus + Vector3.yAxis * 9)
	model.PrimaryPart = Build.anchor(model, "Mirror Axle", Vector3.one, pose)
	Visuals.place(model, "heliostat", pose, {
		name = "Heliostat Reflector",
		material = Enum.Material.Metal,
		fallbackShape = "None",
	})
	Visuals.place(model, "heliostat_inlay", pose, {
		name = "Reflector Engraving",
		color = GOLD,
		material = Enum.Material.Neon,
		fallbackShape = "None",
	})
	model:SetAttribute("MirrorIndex", index)
	model:SetAttribute("FocusPosition", focus)
	CollectionService:AddTag(model, "FxMirror")
end

function Solar.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local focus = Ground.at(island, -48, 0, -13)
	local court = Build.disc(
		island.geometry,
		"Collector Court",
		focus - Vector3.yAxis * 0.35,
		34,
		0.74,
		Enum.Material.Metal,
		Color3.fromRGB(77, 57, 64),
		true
	)
	local frame = CFrame.new(focus + Vector3.yAxis * 0.02) * island.frame.Rotation
	Visuals.walkSurface(court, "collector_court", frame)
	Visuals.place(island.geometry, "collector_court_inlay", frame, {
		name = "Collector Circuit",
		color = GOLD,
		material = Enum.Material.Neon,
		floorWide = true,
		fallbackShape = "None",
	})
	local pad = Ground.pad(ctx, island, "SolarFocus", focus, 8, WHITE_GOLD)
	Visuals.place(
		island.geometry,
		"lift_column_beam",
		CFrame.new(pad.Position + Vector3.yAxis * 9),
		{
			name = "Focused Sunlight",
			scale = Vector3.new(4.65, 18, 4.65),
			color = WHITE_GOLD,
			material = Enum.Material.Neon,
			transparency = 0.89,
			fallbackShape = "None",
		}
	)
	Build.pointLight(pad, WHITE_GOLD, 25, 1.65)
	for index = 1, 8 do
		local angle = (index / 8) * 2 * math.pi + math.pi / 8
		local radial =
			island.frame:VectorToWorldSpace(Vector3.new(math.cos(angle), 0, math.sin(angle)))
		mirror(island, focus + radial * 27, focus, index)
	end
end

return Solar
