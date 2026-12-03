--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local StormSpire = {}

function StormSpire.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local color = island.accent
	local pad = Ground.at(island, 0, 0.22, 5)
	local padAnchor = Ground.pad(ctx, island, "EnergyPad", pad, 10, color)
	Masonry.board(ctx, parent, "EnergyUpgrades", Ground.at(island, -28, 0, 2), pad, color)
	Build.info(ctx, "storm_spire", Ground.at(island, 24, 0, 5), Ground.at(island, 0, 0, 28), color)

	local center = Ground.at(island, 0, 0, -27)
	Build.disc(
		parent,
		"Conduit Foundation",
		center + Vector3.yAxis * 0.4,
		14,
		0.8,
		Enum.Material.Basalt,
		Build.black
	)
	Build.disc(
		parent,
		"Upper Plinth",
		center + Vector3.yAxis * 1.4,
		10,
		1.2,
		Enum.Material.Slate,
		Build.slate
	)
	Build.disc(
		parent,
		"Storm Spire",
		center + Vector3.yAxis * 21,
		4.5,
		42,
		Enum.Material.Basalt,
		Build.charcoal
	)
	Build.disc(
		parent,
		"Lightning Source",
		center + Vector3.yAxis * 41.5,
		3.8,
		2.2,
		Enum.Material.Neon,
		color
	)
	for index = 1, 4 do
		local ring = center + Vector3.yAxis * (4 + index * 8)
		local radius = 11 - index * 0.87
		Build.ring(
			parent,
			"Induction Coil",
			ring,
			radius,
			12,
			0.82,
			0.51,
			Enum.Material.Metal,
			Build.ash
		)
		Build.ring(
			parent,
			"Conduit Discharge",
			ring + Vector3.yAxis * 0.32,
			radius,
			12,
			0.27,
			0.13,
			Enum.Material.Neon,
			color
		)
	end
	for _, side in { -1, 1 } do
		local pylon = Ground.at(island, side * 14, 0, -12)
		Props.pier(parent, CFrame.lookAt(pylon, pad), 6.5, 2.2)
		Props.shard(
			parent,
			pylon + Vector3.yAxis * 6.2,
			3.5,
			1.15,
			CFrame.Angles(0, math.pi / 4, 0),
			Enum.Material.Neon,
			color
		)
	end
	Build.pointLight(padAnchor, color, 22, 1.2)
end

return StormSpire
