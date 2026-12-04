--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)
local Visuals = require(script.Parent.PropVisuals)

local StormSpire = {}

function StormSpire.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local color = island.accent
	local pad = Ground.at(island, 0, 0.22, 5)
	local padAnchor = Ground.pad(ctx, island, "EnergyPad", pad, 10, color)
	Build.placeBoard(ctx.boards, "EnergyUpgrades", color)
	Build.info(ctx, "storm_spire", color)

	local center = Ground.at(island, 0, 0, -27)
	local landmark = CFrame.new(center) * island.frame.Rotation
	Visuals.place(parent, "storm_spire_foundation", landmark, {
		name = "Conduit Foundation and Upper Plinth",
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(parent, "storm_spire", landmark, {
		name = "Storm Spire",
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(parent, "storm_spire_inlay", landmark, {
		name = "Induction Coils and Lightning Source",
		color = color,
		material = Enum.Material.Neon,
		floorWide = true,
		fallbackShape = "None",
	})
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
