--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)
local Routes = require(script.Parent.Routes)

local PaleHollow = {}

function PaleHollow.build(ctx: Build.Context, world: Folder)
	local parent = Build.folder(ctx.geometry, "Pale Hollow")
	parent:SetAttribute("Floor", 1)
	local accent = Build.zone("pale_hollow").accent
	local rng = Random.new(207)
	local origin = Vector3.zero
	Masonry.field(ctx, parent, "pale_field", origin + Vector3.yAxis * 0.18, 92, accent)
	Build.region(ctx, "pale_hollow", CFrame.new(0, 27, 0), Vector3.new(238, 62, 238))
	Build.spawn(ctx, "pale_hollow", Vector3.new(0, 0.35, 63), origin)
	Routes.sign(ctx, "pale_hollow", CFrame.lookAt(Vector3.new(21, 0, 78), Vector3.new(0, 0, 67)))
	Masonry.deck(
		parent,
		"Spawn Plaza",
		Vector3.new(0, 0.14, 63),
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
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.35, 63), Vector3.new(12, 0.35, 18))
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
		Vector3.new(0, 0.20, 63),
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
		Vector3.new(0, 0.2, 63),
		6.08,
		8,
		0.24,
		0.08,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 8
	)
	for _, side in { -1, 1 } do
		Props.lantern(parent, Vector3.new(9.8 * side, 0.14, 62), accent, true)
		Build.stroke(
			parent,
			"Spawn Plaza Inlay",
			Vector3.new(side * 30.6, 0.185, 50),
			Vector3.new(side * 30.6, 0.185, 76),
			0.27,
			0.06,
			Enum.Material.Neon,
			accent
		)
	end

	local boards = {
		{ id = "EssenceUpgrades", position = Vector3.new(-32, 0.28, -55) },
		{ id = "Ascend", position = Vector3.new(32, 0.28, -55) },
		{ id = "AscensionUpgrades", position = Vector3.new(58, 0.28, -26) },
	}
	for _, board in boards do
		Masonry.board(ctx, parent, board.id, board.position, origin, accent)
	end
	Masonry.board(ctx, parent, "Classes", Vector3.new(-28, 0.14, 62), Vector3.new(0, 0, 62), accent)
	Build.info(ctx, "essence", Vector3.new(-38, 0, 49), Vector3.new(-18, 0, 64), accent)
	Build.info(ctx, "upgrades", Vector3.new(-57, 0, -42), origin, accent)
	Build.info(ctx, "ascension", Vector3.new(55, 0, -61), origin, accent)
	Build.info(ctx, "classes", Vector3.new(-40, 0, 77), Vector3.new(-10, 0, 63), accent)
	Build.info(ctx, "teleport", Vector3.new(37, 0, 88), Vector3.new(8, 0, 66), accent)

	for _, spot in
		{
			Vector3.new(-54, 0, 20),
			Vector3.new(-58, 0, 67),
			Vector3.new(-52, 0, 84),
			Vector3.new(33, 0, 66),
			Vector3.new(65, 0, 17),
			Vector3.new(71, 0, -45),
			Vector3.new(31, 0, -77),
			Vector3.new(21, 0, -67),
			Vector3.new(-48, 0, -35),
			Vector3.new(-67, 0, -17),
			Vector3.new(-67, 0, 70),
			Vector3.new(55, 0, 83),
			Vector3.new(-27, 0, 48),
		}
	do
		Props.crystalTree(parent, spot, rng:NextNumber(12, 27), rng)
		Props.rock(parent, spot + Vector3.new(3, 0, -2), rng:NextNumber(0.7, 1.75), rng)
	end

	Props.arch(parent, CFrame.new(-35, 0, 58) * CFrame.Angles(0, -0.75, 0), 6.1, 6.8, 1.5)
	Props.arch(parent, CFrame.new(37, 0, 57) * CFrame.Angles(0, 0.58, 0), 6.6, 7.1, 1.7)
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
