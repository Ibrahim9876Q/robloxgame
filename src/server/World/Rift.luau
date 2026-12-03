--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local ModelKit = require(script.Parent.ModelKit)
local Props = require(script.Parent.Props)

local Rift = {}

function Rift.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local parent = island.geometry
	local color = island.accent
	local center = Ground.at(island, 0, 0, -20)
	local frame = CFrame.new(center) * island.frame.Rotation * CFrame.Angles(0, math.pi, 0)
	local axis = frame * CFrame.new(0, 10.8, 0)
	local portal = ModelKit.place("RingPortal", frame, 1.35)
	if portal then
		ModelKit.tint(portal, color, Color3.fromRGB(112, 67, 221))
		portal.Parent = parent
	else
		for index = 0, 15 do
			local angle = index * math.pi / 8
			local spoke = axis * CFrame.Angles(0, 0, angle)
			Build.part(
				parent,
				"Rift Segment",
				Vector3.new(4.55, 1.65, 2.4),
				spoke * CFrame.new(0, 9.75, 0),
				Enum.Material.Basalt,
				Build.charcoal
			)
			Build.part(
				parent,
				"Rift Rune",
				Vector3.new(3.1, 0.48, 0.26),
				spoke * CFrame.new(0, 9.75, -1.25),
				Enum.Material.Neon,
				if index % 4 == 0 then Color3.fromRGB(132, 172, 255) else color
			)
		end
	end
	for index, diameter in { 17.0, 13.6, 8.3 } do
		local dial = Build.part(
			parent,
			"Event Horizon",
			Vector3.new(0.25, diameter, diameter),
			axis * CFrame.new(0, 0, -index * 0.43) * CFrame.Angles(0, math.pi / 2, 0),
			if index == 3 then Enum.Material.SmoothPlastic else Enum.Material.Neon,
			if index == 3 then Build.black else color:Lerp(Build.black, index * 0.29)
		)
		dial.Shape = Enum.PartType.Cylinder
		dial.Transparency = if index == 1 then 0.22 else 0
	end
	for step = 1, 4 do
		Build.part(
			parent,
			"Portal Approach Step",
			Vector3.new(18, step * 0.42, 19 - step * 3),
			frame * CFrame.new(0, step * 0.21, 2.1 + step * 0.5),
			Enum.Material.Slate,
			Build.slate,
			true
		)
		Build.part(
			parent,
			"Approach Step Inlay",
			Vector3.new(17.25, 0.08, 0.13),
			frame * CFrame.new(0, step * 0.42 + 0.025, -7.3 + step * 2),
			Enum.Material.Neon,
			color
		)
	end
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
	Masonry.board(
		ctx,
		parent,
		"Transcend",
		Ground.at(island, -27, 0, -7),
		Ground.at(island, -8, 0, 18),
		color
	)
	Masonry.board(
		ctx,
		parent,
		"TranscendUpgrades",
		Ground.at(island, 27, 0, -7),
		Ground.at(island, 8, 0, 18),
		color
	)
	Build.info(ctx, "transcend", Ground.at(island, 19, 0, 24), Ground.at(island, 0, 0, 40), color)
end

return Rift
