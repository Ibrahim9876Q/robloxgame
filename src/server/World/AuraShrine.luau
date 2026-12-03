--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local AuraShrine = {}

local function roof(
	parent: Instance,
	pose: CFrame,
	width: number,
	depth: number,
	rise: number,
	accent: Color3
)
	Build.part(
		parent,
		"Eave Shadow",
		Vector3.new(width, 0.44, depth),
		pose,
		Enum.Material.Basalt,
		Build.black
	)
	local run = depth / 2
	local pitch = math.atan(rise / run)
	local length = math.sqrt(run ^ 2 + rise ^ 2)
	for _, side in { -1, 1 } do
		local roofFace = pose
			* CFrame.new(0, rise / 2 + 0.24, side * depth / 4)
			* CFrame.Angles(side * pitch, 0, 0)
		Build.part(
			parent,
			"Inclined Slate Roof",
			Vector3.new(width, 0.55, length),
			roofFace,
			Enum.Material.Slate,
			Build.slate
		)
		for tile = -4, 4 do
			Build.part(
				parent,
				"Standing Seam",
				Vector3.new(0.19, 0.15, length + 0.14),
				roofFace * CFrame.new(tile * width / 9, 0.33, 0),
				Enum.Material.Metal,
				Build.ash
			)
		end
		Build.part(
			parent,
			"Eave Inlay",
			Vector3.new(width - 0.6, 0.12, 0.14),
			pose * CFrame.new(0, 0.02, side * (run + 0.03)),
			Enum.Material.Neon,
			accent
		)
		for _, sideX in { -1, 1 } do
			local corner = pose
				* CFrame.new(sideX * (width / 2 - 0.55), 0.4, side * (run - 0.22))
				* CFrame.Angles(side * -0.4, 0, sideX * 0.28)
			Build.part(
				parent,
				"Swept Eave Tip",
				Vector3.new(2.5, 0.51, 1.6),
				corner,
				Enum.Material.Basalt,
				Build.ash
			)
		end
	end
	Build.part(
		parent,
		"Roof Ridge",
		Vector3.new(width + 1, 0.72, 1.12),
		pose * CFrame.new(0, rise + 0.35, 0),
		Enum.Material.Basalt,
		Build.black
	)
end

function AuraShrine.build(ctx: Build.Context)
	local parent = Build.folder(ctx.geometry, "Aura Shrine")
	local accent = Build.zone("aura_shrine").accent
	local violet = Color3.fromRGB(165, 111, 255)
	local center = Vector3.new(-181, 0, 0)
	local pose = CFrame.lookAt(center, center + Vector3.xAxis)
	local rng = Random.new(1641)
	Build.region(ctx, "aura_shrine", Vector3.new(-185, 28, 0), Vector3.new(114, 85, 132))

	for step = 1, 4 do
		local height = step * 0.8
		Masonry.deck(
			parent,
			"Shrine Terrace",
			center + Vector3.new(0, height, 0),
			58 - step * 4,
			47 - step * 3,
			0.81,
			Enum.Material.Slate,
			if step % 2 == 0 then Build.slate else Build.charcoal
		)
	end
	local floor = center + Vector3.new(0, 3.28, 0)
	Masonry.circle(parent, floor, 6.75, accent)
	Build.anchor(
		ctx.pads,
		"TitleShrine",
		Vector3.new(5, 0.24, 5),
		CFrame.new(floor + Vector3.new(0, 0.13, 0))
	)
	for _, x in { -13, 13 } do
		for _, z in { -12, 12 } do
			local column = pose * CFrame.new(x, 3.2, z)
			Props.pier(parent, column, 12.6, 1.87)
			Build.part(
				parent,
				"Shrine Pilaster Inlay",
				Vector3.new(0.14, 10.4, 0.16),
				column * CFrame.new(0, 6.8, -1),
				Enum.Material.Neon,
				violet
			)
		end
	end
	roof(parent, pose * CFrame.new(0, 15.9, 0), 34, 33, 4.7, violet)
	Build.part(
		parent,
		"Upper Loft",
		Vector3.new(16, 3.2, 13),
		pose * CFrame.new(0, 20.9, 0),
		Enum.Material.Basalt,
		Build.black
	)
	roof(parent, pose * CFrame.new(0, 22.3, 0), 24, 22, 4.05, accent)
	Build.part(
		parent,
		"Shrine Cupola",
		Vector3.new(9, 2, 9),
		pose * CFrame.new(0, 26.1, 0),
		Enum.Material.Slate,
		Build.slate
	)
	roof(parent, pose * CFrame.new(0, 27.3, 0), 14, 14, 3.15, violet)
	Props.shard(
		parent,
		center + Vector3.new(0, 30.4, 0),
		3.8,
		0.9,
		CFrame.Angles(0, math.pi / 4, 0),
		Enum.Material.Neon,
		accent
	)

	for _, sign in { -1, 1 } do
		local pedestal = pose:PointToWorldSpace(Vector3.new(sign * 11, 3.2, 5.5))
		Build.disc(
			parent,
			"Aura Pedestal",
			pedestal + Vector3.new(0, 0.63, 0),
			2.35,
			1.26,
			Enum.Material.Basalt,
			Build.black
		)
		Build.disc(
			parent,
			"Display Setting",
			pedestal + Vector3.new(0, 1.29, 0),
			2.58,
			0.17,
			Enum.Material.Neon,
			if sign == 1 then accent else violet
		)
		Props.shard(
			parent,
			pedestal + Vector3.new(0, 2, 0),
			2.1,
			0.74,
			CFrame.Angles(0.24, math.pi / 4, 0.26),
			Enum.Material.Glacier,
			Build.white
		)
		Props.lantern(parent, pose:PointToWorldSpace(Vector3.new(sign * 10, 0, -25)), accent, true)
		Props.fence(
			parent,
			pose:PointToWorldSpace(Vector3.new(sign * 24, 0, 17)),
			pose:PointToWorldSpace(Vector3.new(sign * 24, 0, -17))
		)
		for _, distance in { -27, -10, 17, 32 } do
			local grove =
				pose:PointToWorldSpace(Vector3.new(sign * rng:NextNumber(27, 37), 0, distance))
			Props.crystalTree(parent, grove, rng:NextNumber(11, 20), rng)
			Props.rock(parent, grove + Vector3.new(2, 0, -4), 1.1, rng)
		end
	end

	local board = Vector3.new(-165, 0.25, -26)
	Masonry.deck(parent, "Titles Terrace", board, 18, 14, 0.55, Enum.Material.Slate, Build.charcoal)
	Build.board(ctx, "Titles", board, Vector3.new(-163, 0, 0), accent)
end

return AuraShrine
