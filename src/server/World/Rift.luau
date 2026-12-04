--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)
local Visuals = require(script.Parent.PropVisuals)

local Rift = {}

function Rift.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local color = island.accent
	local center = Ground.at(island, 0, 0, -20)
	local frame = CFrame.new(center) * island.frame.Rotation * CFrame.Angles(0, math.pi, 0)
	local axis = frame * CFrame.new(0, 10.8, 0)
	Props.portalRing(parent, frame, 1.35, color)
	for index, diameter in { 17.0, 13.6, 8.3 } do
		Props.portalHorizon(
			parent,
			axis * CFrame.new(0, 0, -index * 0.43),
			diameter,
			0.25,
			if index == 3 then Build.black else color:Lerp(Build.black, index * 0.29),
			index < 3,
			if index == 1 then 0.22 else nil
		)
	end
	local group = "Rift Approach"
	for step = 1, 4 do
		local collider = Build.part(
			parent,
			"Portal Approach Step",
			Vector3.new(18, step * 0.42, 19 - step * 3),
			frame * CFrame.new(0, step * 0.21, 2.1 + step * 0.5),
			Enum.Material.Slate,
			Build.slate,
			true
		)
		collider.CastShadow = false
		Visuals.failureFallback(collider, group)
	end
	Visuals.place(parent, "rift_stairs", frame, {
		name = "Carved Rift Approach",
		fallbackShape = "None",
		fallbackGroup = group,
	})
	Visuals.place(parent, "rift_stairs_inlay", frame, {
		name = "Rift Approach Engraving",
		material = Enum.Material.Neon,
		color = color,
		fallbackShape = "None",
	})
	local glow =
		Build.anchor(parent, "Rift Light Socket", Vector3.one, frame * CFrame.new(0, 10, -2))
	Build.pointLight(glow, color, 29, 1.65)
	for _, side in { -1, 1 } do
		Props.lantern(
			parent,
			Ground.at(island, side * 12, 0, 4),
			Color3.fromRGB(251, 198, 158),
			true
		)
	end
	Build.placeBoard(ctx.boards, "Transcend", color)
	Build.placeBoard(ctx.boards, "TranscendUpgrades", color)
	Build.info(ctx, "transcend", color)
end

return Rift
