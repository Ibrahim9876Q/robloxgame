--!strict

local Build = require(script.Parent.Build)
local ActivityArt = require(script.Parent.Phase15ActivityArt)
local Ground = require(script.Parent.CosmosGround)

local Comet = {}
local LANDINGS = {
	Vector2.new(-66, 35),
	Vector2.new(-39, 31),
	Vector2.new(-29, 12),
	Vector2.new(-64, 9),
	Vector2.new(-44, -15),
	Vector2.new(-72, -21),
	Vector2.new(-30, -38),
	Vector2.new(-52, -49),
}

function Comet.build(_ctx: Build.Context, world: Folder, island: Ground.Island)
	local comets = Build.model(world, "Comets", Enum.ModelStreamingMode.Persistent)
	local radar = Ground.surface(island, -14, 36)
	ActivityArt.comet(island.geometry, CFrame.lookAt(radar, radar + island.frame.ZVector))
	for index, site in LANDINGS do
		local floor = Ground.surface(island, site.X, site.Y)
		Build.anchor(
			comets,
			"Landing" .. index,
			Vector3.new(3, 0.4, 3),
			CFrame.new(floor - Vector3.yAxis * 0.2)
		)
		ActivityArt.cometImpact(
			island.geometry,
			CFrame.new(floor + Vector3.yAxis * 0.09) * CFrame.Angles(0, index * 0.81, 0)
		)
	end

	for _, z in { -61, 43 } do
		for i = 0, 2 do
			local position = Ground.surface(island, -96 + i * 3.8, z + i * 4.5)
			local tilt = island.frame.Rotation * CFrame.Angles(-0.27, z * 0.021, 0.18 * i)
			Ground.crystal(island, position, 23 - i * 4.4, 5.9 - i * 0.76, tilt)
		end
	end
end

return Comet
