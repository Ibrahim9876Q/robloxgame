--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local StormSpire = {}

function StormSpire.build(ctx: Build.Context)
	local parent = Build.folder(ctx.geometry, "Storm Spire")
	local accent = Build.zone("storm_spire").accent
	local rng = Random.new(4826)
	local center = Vector3.new(216, 24.18, 0)
	Build.region(ctx, "storm_spire", Vector3.new(199, 49, 0), Vector3.new(94, 73, 124))

	local pad = Vector3.new(181, 24.24, 0)
	Masonry.circle(parent, pad, 10, accent)
	Build.pad(ctx, "EnergyPad", pad + Vector3.new(0, 0.06, 0), 10)
	Build.board(ctx, "EnergyUpgrades", Vector3.new(184, 24.3, -24), pad, accent)
	Masonry.deck(
		parent,
		"Energy Board Terrace",
		Vector3.new(184, 24.3, -24),
		18,
		11,
		0.7,
		Enum.Material.Basalt,
		Build.charcoal
	)
	Props.fence(parent, Vector3.new(154, 24.1, 31), Vector3.new(194, 24.1, 42))
	Props.fence(parent, Vector3.new(154, 24.1, -31), Vector3.new(167, 24.1, -38))

	Build.disc(
		parent,
		"Spire Footing",
		center + Vector3.new(0, 0.55, 0),
		12.8,
		1.1,
		Enum.Material.Basalt,
		Build.black,
		true
	)
	Build.disc(
		parent,
		"Spire Plinth",
		center + Vector3.new(0, 1.34, 0),
		10,
		0.68,
		Enum.Material.Slate,
		Build.slate,
		true
	)
	Build.disc(
		parent,
		"Stepped Spire",
		center + Vector3.new(0, 14, 0),
		5.6,
		26,
		Enum.Material.Basalt,
		Build.charcoal,
		true
	)
	Build.disc(
		parent,
		"Tower Shaft",
		center + Vector3.new(0, 35.1, 0),
		3.65,
		23.8,
		Enum.Material.Slate,
		Build.slate
	)
	Build.disc(
		parent,
		"Insulator",
		center + Vector3.new(0, 48, 0),
		4.65,
		1.5,
		Enum.Material.Metal,
		Build.ash
	)
	Props.shard(
		parent,
		center + Vector3.new(0, 48.45, 0),
		9.8,
		1.72,
		CFrame.Angles(0, math.pi / 4, 0),
		Enum.Material.Neon,
		accent
	)

	for index = 1, 6 do
		local level = 7.5 + index * 6.15
		local radius = 10.75 - index * 0.87
		local ringCenter = center + Vector3.new(0, level, 0)
		Build.ring(
			parent,
			"Power Coil",
			ringCenter,
			radius,
			20,
			0.82,
			0.51,
			Enum.Material.Metal,
			Build.ash
		)
		Build.ring(
			parent,
			"Coil Discharge",
			ringCenter + Vector3.new(0, 0.29, 0),
			radius,
			20,
			0.27,
			0.12,
			Enum.Material.Neon,
			accent
		)
	end

	for index = 0, 3 do
		local angle = index * math.pi / 2 + math.pi / 4
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local foot = center + radial * 8.1
		local strutEnd = center + radial * 3.65 + Vector3.new(0, 36, 0)
		Build.stroke(
			parent,
			"Conductive Buttress",
			foot,
			strutEnd,
			1.1,
			0.85,
			Enum.Material.Metal,
			Build.ash
		)
		local pylon = center + radial * 15
		Props.pier(parent, CFrame.lookAt(pylon, center), 5.1, 2.3)
		Props.shard(
			parent,
			pylon + Vector3.new(0, 5.2, 0),
			4.55,
			1.06,
			CFrame.Angles(0.18, angle, 0.14),
			Enum.Material.Neon,
			accent
		)
		local pathStart = pylon - radial * 0.9 + Vector3.new(0, 0.05, 0)
		Build.stroke(
			parent,
			"Buried Conductive Line",
			pathStart,
			center + radial * 11 + Vector3.new(0, 0.05, 0),
			0.2,
			0.08,
			Enum.Material.Neon,
			accent
		)
	end

	for _, spot in
		{
			Vector3.new(166, 24, -42),
			Vector3.new(174, 24, 36),
			Vector3.new(192, 24, 43),
			Vector3.new(211, 24, -43),
			Vector3.new(227, 24, -27),
			Vector3.new(231, 24, 30),
		}
	do
		Props.rock(parent, spot, 1.8, rng)
		Props.crystalTree(parent, spot + Vector3.new(1.5, 0, 2), rng:NextNumber(9, 16), rng)
	end
	Props.lantern(parent, Vector3.new(170, 24.16, -13), accent, true)
	Props.lantern(parent, Vector3.new(174, 24.16, 12), accent, true)
end

return StormSpire
