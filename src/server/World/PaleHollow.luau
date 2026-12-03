--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)
local Routes = require(script.Parent.Routes)

local PaleHollow = {}

PaleHollow.arrival = Vector3.new(0, 0.35, 81)

function PaleHollow.build(ctx: Build.Context, world: Folder)
	local parent = Build.folder(ctx.geometry, "Pale Hollow")
	parent:SetAttribute("Floor", 1)
	local accent = Build.zone("pale_hollow").accent
	local rng = Random.new(207)
	local origin = Vector3.zero
	local arrival = PaleHollow.arrival
	local approach = Vector3.new(arrival.X, 0, arrival.Z)
	Masonry.field(ctx, parent, "pale_field", origin + Vector3.yAxis * 0.18, 92, accent)
	Build.region(ctx, "pale_hollow", CFrame.new(0, 27, 0), Vector3.new(238, 62, 238))
	Build.spawn(ctx, "pale_hollow", arrival, origin)
	Routes.sign(ctx, "pale_hollow", CFrame.lookAt(Vector3.new(-45, 0, 96), approach))
	Masonry.deck(
		parent,
		"Spawn Plaza",
		approach + Vector3.yAxis * 0.14,
		63,
		29,
		1.1,
		Enum.Material.Slate,
		Build.slate,
		"Spawn"
	)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(8, 0.5, 8)
	spawn.CFrame = CFrame.lookAt(arrival, origin + Vector3.yAxis * arrival.Y)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.CanQuery = false
	spawn.CastShadow = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = world

	Build.ring(
		parent,
		"Arrival Seal",
		approach + Vector3.yAxis * 0.20,
		5.25,
		12,
		0.2,
		0.08,
		Enum.Material.Neon,
		accent
	)
	Build.ring(
		parent,
		"Arrival Seal Outer",
		approach + Vector3.yAxis * 0.2,
		6.08,
		8,
		0.24,
		0.08,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 8
	)
	for _, side in { -1, 1 } do
		Props.lantern(parent, approach + Vector3.new(9.8 * side, 0.14, -1), accent, true)
		Build.stroke(
			parent,
			"Spawn Plaza Inlay",
			approach + Vector3.new(side * 30.6, 0.185, -13),
			approach + Vector3.new(side * 30.6, 0.185, 13),
			0.27,
			0.06,
			Enum.Material.Neon,
			accent
		)
	end

	local boards = {
		{ id = "EssenceUpgrades", position = Vector3.new(-26, 0.28, 56), target = approach },
		{ id = "Ascend", position = Vector3.new(26, 0.28, 56), target = approach },
		{ id = "AscensionUpgrades", position = Vector3.new(58, 0.28, -26), target = origin },
	}
	for _, board in boards do
		Masonry.board(ctx, parent, board.id, board.position, board.target, accent)
	end
	Build.panel(
		ctx.boards,
		"Achievements",
		Vector3.new(62, 0, 74),
		Vector3.new(22, 0, 79),
		Color3.fromRGB(246, 129, 229),
		35,
		13
	):SetAttribute("Floor", 1)
	Masonry.board(
		ctx,
		parent,
		"Classes",
		Vector3.new(-51, 0.14, 12),
		Vector3.new(-21, 0, 35),
		accent
	)
	Build.info(ctx, "essence", Vector3.new(0, 0, -56), approach, accent)
	Build.info(ctx, "upgrades", Vector3.new(-47, 0, 45), Vector3.new(-22, 0, 73), accent)
	Build.info(ctx, "ascension", Vector3.new(47, 0, 45), Vector3.new(22, 0, 73), accent)
	Build.info(ctx, "classes", Vector3.new(-67, 0, 26), Vector3.new(-38, 0, 31), accent)
	Build.info(ctx, "teleport", Vector3.new(38, 0, 97), approach, accent)

	for _, spot in
		{
			Vector3.new(-54, 0, 20),
			Vector3.new(-58, 0, 67),
			Vector3.new(-52, 0, 84),
			Vector3.new(78, 0, 51),
			Vector3.new(65, 0, 17),
			Vector3.new(71, 0, -45),
			Vector3.new(31, 0, -77),
			Vector3.new(21, 0, -67),
			Vector3.new(-48, 0, -35),
			Vector3.new(-67, 0, -17),
			Vector3.new(-67, 0, 70),
			Vector3.new(62, 0, 94),
			Vector3.new(-42, 0, 34),
		}
	do
		Props.crystalTree(parent, spot, rng:NextNumber(12, 27), rng)
		Props.rock(parent, spot + Vector3.new(3, 0, -2), rng:NextNumber(0.7, 1.75), rng)
	end

	Props.arch(parent, CFrame.new(-66, 0, 49) * CFrame.Angles(0, -0.75, 0), 6.1, 6.8, 1.5)
	Props.arch(parent, CFrame.new(67, 0, 48) * CFrame.Angles(0, 0.58, 0), 6.6, 7.1, 1.7)
	Props.pier(parent, CFrame.new(-43, 0, -41), 7, 1.8, true)
	Props.pier(parent, CFrame.new(44, 0, 46), 5.2, 1.5, true)
	Props.fence(parent, Vector3.new(-19, 0, -77), Vector3.new(-40, 0, -74))
	Props.fence(parent, Vector3.new(-40, 0, -74), Vector3.new(-43, 0, -49))

	local plazaSign = CFrame.lookAt(Vector3.new(0, 7.2, -73), Vector3.new(0, 7.2, 0))
	Build.sign(parent, "Hollow Name", plazaSign, 18, 2.85, Build.zone("pale_hollow").name, accent)
	for _, x in { -9.4, 9.4 } do
		Props.pier(parent, plazaSign * CFrame.new(x, -7.2, 0.15), 8.3, 1.25)
	end
end

return PaleHollow
