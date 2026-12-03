--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)

local Comet = {}
local ICE = Color3.fromRGB(130, 194, 220)
local LANDINGS = {
	Vector2.new(-66, 35),
	Vector2.new(-39, 31),
	Vector2.new(-18, 12),
	Vector2.new(-64, 9),
	Vector2.new(-44, -15),
	Vector2.new(-72, -21),
	Vector2.new(-23, -38),
	Vector2.new(-52, -49),
}

function Comet.build(_ctx: Build.Context, world: Folder, island: Ground.Island)
	local comets = Build.model(world, "Comets", Enum.ModelStreamingMode.Persistent)
	for index, site in LANDINGS do
		local floor = Ground.at(island, site.X, 0, site.Y)
		Ground.crater(island, floor, 8.4, ICE)
		Build.anchor(
			comets,
			"Landing" .. index,
			Vector3.new(3, 0.4, 3),
			CFrame.new(floor - Vector3.yAxis * 0.2)
		)
		Build.ring(
			island.geometry,
			"Frozen Impact Vein",
			floor + Vector3.yAxis * 0.09,
			6.45,
			10,
			0.18,
			0.07,
			Enum.Material.Neon,
			island.accent,
			index * 0.81
		)
	end

	local rng = Random.new(5094)
	for index = 1, 13 do
		local z = -78 + index * 8.5
		local edge = math.sqrt(island.radius ^ 2 - z ^ 2)
		local x = -edge + rng:NextNumber(7, 12)
		local position = Ground.at(island, x, 0, z)
		local height = rng:NextNumber(13, 33)
		Build.wedge(
			island.geometry,
			"Glacial Escarpment",
			Vector3.new(rng:NextNumber(9, 16), height, 18),
			island.frame
				* CFrame.new(x, height * 0.34, z)
				* CFrame.Angles(0, rng:NextNumber(0.9, 1.9), 0.13),
			Enum.Material.Glacier,
			island.stone:Lerp(ICE, rng:NextNumber(0.2, 0.69))
		)
		if index % 2 == 1 then
			Ground.crystal(
				island,
				position + Vector3.yAxis * (height * 0.58),
				height * 0.54,
				3.15,
				CFrame.Angles(-0.3, index, 0.31)
			)
		end
	end
end

return Comet
