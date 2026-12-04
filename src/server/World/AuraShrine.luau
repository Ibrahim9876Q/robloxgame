--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)
local Visuals = require(script.Parent.PropVisuals)

local AuraShrine = {}

function AuraShrine.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local color = island.accent
	local center = Ground.at(island, 0, 0.22, 0)
	local face = CFrame.new(center) * island.frame.Rotation * CFrame.Angles(0, math.pi, 0)
	Visuals.place(parent, "aura_dial", face, {
		name = "Title Shrine Dial",
		fallbackColor = Build.slate,
		fallbackShape = "CylinderY",
	})
	Visuals.place(parent, "aura_dial_inlay", face, {
		name = "Title Shrine Engraving",
		material = Enum.Material.Neon,
		color = color,
		fallbackShape = "RingY",
	})
	Build.pad(ctx, "TitleRoll", center + Vector3.yAxis * 0.1, 7.5):SetAttribute("Radius", 7.5)
	Build.anchor(ctx.pads, "TitleShrine", Vector3.new(5, 0.24, 5), face)
	Build.placeBoard(ctx.boards, "Rarities", color)
	Build.placeBoard(ctx.boards, "Titles", color)
	Build.info(ctx, "titles", color)

	Visuals.place(parent, "aura_orbit", CFrame.new(center - Vector3.yAxis * 0.16), {
		name = "Orbital Observatory Inlay",
		fallbackColor = Build.ash,
		fallbackShape = "RingY",
	})
	for _, side in { -1, 1 } do
		local arch = island.frame * CFrame.new(side * 22, 0, -17) * CFrame.Angles(0, math.pi, 0)
		Props.arch(parent, arch, 9.5, 12, 1.65, color)
		Props.lantern(
			parent,
			Ground.at(island, side * 11.2, 0, 12),
			Color3.fromRGB(255, 207, 165),
			true
		)
		Ground.crystal(island, Ground.at(island, side * 16, 0, -20), 13, 2.2, arch.Rotation)
	end
end

return AuraShrine
