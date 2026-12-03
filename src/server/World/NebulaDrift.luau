--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)

local Nebula = {}

function Nebula.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local field = Ground.at(island, -45, 0.06, -14)
	Build.part(
		parent,
		"Drift Basin",
		Vector3.new(62, 0.6, 80),
		island.frame * CFrame.new(-45, -0.24, -14),
		Enum.Material.Marble,
		Color3.fromRGB(140, 95, 163),
		true
	)
	Ground.field(ctx, island, "nebula_field", field, Vector2.new(62, 80))
	for _, x in { -76, -14 } do
		Build.stroke(
			parent,
			"Nebula Survey Line",
			Ground.at(island, x, 0.09, -54),
			Ground.at(island, x, 0.09, 26),
			0.24,
			0.1,
			Enum.Material.Neon,
			island.accent
		)
	end
	for _, z in { -52, -36, -20, -4, 12, 24 } do
		for _, side in { -1, 1 } do
			local x = -45 + side * 26
			Build.stroke(
				parent,
				"Drift Survey Etching",
				Ground.at(island, x, 0.1, z),
				Ground.at(island, x - side * 5.2, 0.1, z - 2.9),
				0.22,
				0.055,
				Enum.Material.Neon,
				island.accent:Lerp(Build.bone, 0.32)
			).Transparency =
				0.39
		end
	end

	local rng = Random.new(7739)
	for index = 1, 13 do
		local z = -72 + index * 9
		local x = -math.sqrt(island.radius ^ 2 - z ^ 2) + 14
		local azimuth = rng:NextNumber(0, math.pi * 2)
		local position = Ground.at(island, x, 0, z)
		local tilt = CFrame.Angles(-0.24, azimuth, rng:NextNumber(-0.56, 0.2))
		Ground.crystal(island, position, rng:NextNumber(12, 31), rng:NextNumber(2.3, 6), tilt)
		if index % 3 == 0 then
			local haze = Ground.ball(
				parent,
				"Nebula Haze",
				Vector3.new(21, 9, 25),
				CFrame.new(position + Vector3.yAxis * 4) * CFrame.Angles(0, azimuth, 0),
				Enum.Material.Neon,
				if index % 2 == 0 then island.accent else Color3.fromRGB(148, 88, 255)
			)
			haze.Transparency = 0.9
			CollectionService:AddTag(haze, "FxNebulaHaze")
		end
	end
	local lamp = Build.anchor(
		parent,
		"Nebula Light",
		Vector3.one,
		CFrame.new(Ground.at(island, -85, 5, -18))
	)
	Build.pointLight(lamp, island.accent, 23, 1.25)
end

return Nebula
