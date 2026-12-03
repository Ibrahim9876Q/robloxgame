--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local ModelKit = require(script.Parent.ModelKit)
local Props = require(script.Parent.Props)

local AuraShrine = {}

function AuraShrine.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local color = island.accent
	local center = Ground.at(island, 0, 0.22, 0)
	local face = CFrame.new(center) * island.frame.Rotation * CFrame.Angles(0, math.pi, 0)
	local rollPad = ModelKit.place("RollPad", face)
	if rollPad then
		ModelKit.tint(rollPad, color, Color3.fromRGB(154, 112, 255))
		rollPad.Parent = parent
	else
		Masonry.circle(parent, center, 7.5, color)
	end
	Build.pad(ctx, "TitleRoll", center + Vector3.yAxis * 0.1, 7.5):SetAttribute("Radius", 7.5)
	Build.anchor(ctx.pads, "TitleShrine", Vector3.new(5, 0.24, 5), face)
	Build.panel(
		ctx.boards,
		"Rarities",
		Ground.at(island, 0, 4.75, -12),
		Ground.at(island, 0, 0, 22),
		color,
		33,
		15
	)
	Masonry.board(
		ctx,
		parent,
		"Titles",
		Ground.at(island, -29, 0, -5),
		Ground.at(island, -9, 0, 17),
		color
	)
	Build.info(ctx, "titles", Ground.at(island, 28, 0, -2), Ground.at(island, 9, 0, 17), color)

	Build.ring(
		parent,
		"Orbital Observatory Inlay",
		center - Vector3.yAxis * 0.16,
		18.5,
		16,
		0.24,
		0.08,
		Enum.Material.Metal,
		Build.ash
	)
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
