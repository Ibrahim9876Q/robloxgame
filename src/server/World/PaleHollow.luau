--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local PaleHollow = {}

function PaleHollow.build(ctx: Build.Context, world: Folder)
	local parent = Build.folder(ctx.geometry, "Pale Hollow")
	local accent = Build.zone("pale_hollow").accent
	local rng = Random.new(207)
	local origin = Vector3.zero
	Masonry.field(ctx, parent, "pale_field", origin, 80, accent)
	Build.region(ctx, "pale_hollow", Vector3.new(0, 28, 3), Vector3.new(198, 90, 198))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(8, 0.5, 8)
	spawn.CFrame = CFrame.lookAt(Vector3.new(0, 0.35, 54), Vector3.new(0, 0.35, 0))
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
		Vector3.new(0, 0.13, 54),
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
		Vector3.new(0, 0.13, 54),
		6.08,
		8,
		0.24,
		0.08,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 8
	)
	for _, side in { -1, 1 } do
		Props.lantern(parent, Vector3.new(7.8 * side, 0, 53), accent, true)
	end

	local boards = {
		{ id = "EssenceUpgrades", position = Vector3.new(-27, 0.32, -48) },
		{ id = "AscensionUpgrades", position = Vector3.new(26, 0.32, -48) },
		{ id = "Ascend", position = Vector3.new(48, 0.32, -23) },
	}
	for _, board in boards do
		local position = board.position
		local frame = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
		Masonry.deck(
			parent,
			"Board Terrace",
			position,
			18,
			13,
			0.45,
			Enum.Material.Slate,
			Build.slate
		)
		Build.board(ctx, board.id, position, origin, accent)
		for _, side in { -1, 1 } do
			Props.lantern(parent, (frame * CFrame.new(side * 8, -0.15, -3)).Position, accent, false)
		end
	end

	for _, spot in
		{
			Vector3.new(-54, 0, 20),
			Vector3.new(-62, 0, 38),
			Vector3.new(-45, 0, 59),
			Vector3.new(-25, 0, 72),
			Vector3.new(29, 0, 69),
			Vector3.new(59, 0, 47),
			Vector3.new(63, 0, 24),
			Vector3.new(66, 0, -26),
			Vector3.new(53, 0, -47),
			Vector3.new(40, 0, -68),
			Vector3.new(21, 0, -67),
			Vector3.new(-29, 0, -67),
			Vector3.new(-48, 0, -35),
			Vector3.new(-70, 0, -31),
			Vector3.new(-60, 0, 66),
			Vector3.new(60, 0, 68),
			Vector3.new(72, 0, 55),
			Vector3.new(-20, 0, 50),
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
