--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Layout = require(script.Parent.Layout)
local SurfaceArt = require(script.Parent.SurfaceArt)

local Nebula = {}

function Nebula.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local level = island.frame.Position.Y
	local low, high = level, level
	for x = -76, -14, 6.2 do
		for z = -54, 26, 8 do
			local y = Layout.heightAt(Ground.at(island, x, 0, z)) or level
			low, high = math.min(low, y), math.max(high, y)
		end
	end
	local top = high - level + 0.08
	local depth = high - low + 0.73
	local field = Ground.at(island, -45, top, -14)
	local paving = Build.part(
		parent,
		"Drift Basin",
		Vector3.new(62, depth, 80),
		island.frame * CFrame.new(-45, top - depth / 2, -14),
		Enum.Material.Slate,
		Color3.fromRGB(28, 31, 51),
		true
	)
	SurfaceArt.mount(
		parent,
		"nebula_field",
		CFrame.new(field) * island.frame.Rotation,
		nil,
		nil,
		{ paving }
	)
	if top > 0.6 then
		local approach = Build.part(
			parent,
			"Drift Basin Approach",
			Vector3.new(4.2, depth * 0.65, 79),
			island.frame * CFrame.new(-12.05, top - 0.5 - depth * 0.325, -14),
			Enum.Material.Slate,
			island.stone,
			true
		)
		SurfaceArt.mount(
			parent,
			"basin_approach",
			approach.CFrame * CFrame.new(0, approach.Size.Y / 2, 0),
			approach.Size / Vector3.new(4.2, 1.4, 79),
			Color3.new(1, 1, 1):Lerp(island.accent, 0.24),
			{ approach }
		)
	end
	Ground.field(ctx, island, "nebula_field", field, Vector2.new(62, 80))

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
