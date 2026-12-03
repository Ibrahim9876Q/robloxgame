--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)

local Scenery = {}

local function rim(island: Ground.Island, parent: Folder)
	local center = island.frame
	local radius = island.radius - 1.7
	local trim = island.accent:Lerp(Build.bone, 0.27)
	local stone = island.stone:Lerp(Build.bone, 0.5)
	local segments = 32
	for index = 0, segments - 1 do
		-- The bridge meets the island at local +Z. Leave the full landing clear.
		if index >= 7 and index < 9 then
			continue
		end
		local a = index * 2 * math.pi / segments
		local b = (index + 1) * 2 * math.pi / segments
		local first = Vector3.new(math.cos(a), 0, math.sin(a))
		local last = Vector3.new(math.cos(b), 0, math.sin(b))
		local from = center:PointToWorldSpace(first * radius)
		local to = center:PointToWorldSpace(last * radius)
		Build.stroke(parent, "Pale Rim Cap", from, to, 2.2, 0.45, Enum.Material.Limestone, stone)
		Build.stroke(
			parent,
			"Rim Light",
			from + Vector3.yAxis * 0.24,
			to + Vector3.yAxis * 0.24,
			0.61,
			0.13,
			Enum.Material.Neon,
			trim
		).Transparency =
			0.11
		if index % 2 == 0 then
			local stripHeight = Vector3.yAxis * -3.65
			local outside = radius + 1.25
			local skirtStart = center:PointToWorldSpace(first:Lerp(last, 0.13) * outside)
				+ stripHeight
			local skirtEnd = center:PointToWorldSpace(last:Lerp(first, 0.13) * outside)
				+ stripHeight
			Build.stroke(
				parent,
				"Hanging Rim Light",
				skirtStart,
				skirtEnd,
				0.38,
				0.61,
				Enum.Material.Neon,
				island.accent
			).Transparency =
				0.15
		end
	end
end

local function promontory(
	island: Ground.Island,
	parent: Folder,
	at: Vector2,
	height: number,
	variant: number
)
	local frame = island.frame * CFrame.new(at.X, 0, at.Y)
	local paleStone = island.stone:Lerp(Build.bone, 0.56)
	Build.disc(
		parent,
		"Promontory Foundation",
		frame.Position + Vector3.yAxis * 0.08,
		7.45,
		0.2,
		Enum.Material.Limestone,
		island.stone:Lerp(paleStone, 0.48)
	)
	if variant % 2 == 0 then
		Ground.crystal(
			island,
			frame.Position,
			height,
			3.1,
			frame.Rotation * CFrame.Angles(0.1, variant, -0.23)
		)
		for _, side in { -1, 1 } do
			local spur = frame * CFrame.new(side * 3.1, 0, 2.9)
			Ground.crystal(
				island,
				spur.Position,
				height * (0.5 + 0.12 * side),
				1.9,
				spur.Rotation * CFrame.Angles(0.19, side * 0.7, -side * 0.36)
			)
		end
	else
		Build.part(
			parent,
			"Waystone",
			Vector3.new(2.85, height, 2.55),
			frame * CFrame.new(0, height / 2, 0),
			Enum.Material.Marble,
			paleStone
		)
		Build.part(
			parent,
			"Waystone Capital",
			Vector3.new(4, 0.9, 3.5),
			frame * CFrame.new(0, height, 0),
			Enum.Material.Limestone,
			paleStone
		)
		Build.part(
			parent,
			"Waystone Jewel",
			Vector3.new(1.15, 1.15, 1.15),
			frame * CFrame.new(0, height + 1, 0) * CFrame.Angles(0, math.pi / 4, 0.38),
			Enum.Material.Neon,
			island.accent
		)
		local rodY = height * 0.54
		for _, face in { -1, 1 } do
			Build.part(
				parent,
				"Waystone Flute",
				Vector3.new(0.37, height * 0.67, 0.1),
				frame * CFrame.new(0, rodY, face * 1.31),
				Enum.Material.Neon,
				island.accent
			)
		end
	end
end

local function pennants(island: Ground.Island, parent: Folder, x: number, z: number)
	local frame = island.frame * CFrame.new(x, 0, z)
	local bannerColor = island.accent:Lerp(island.stone, 0.38)
	Build.part(
		parent,
		"Pennant Pole",
		Vector3.new(0.34, 12.8, 0.34),
		frame * CFrame.new(0, 6.4, 0),
		Enum.Material.Metal,
		Build.bone
	)
	Build.part(
		parent,
		"Pennant Rail",
		Vector3.new(5.6, 0.26, 0.27),
		frame * CFrame.new(0, 11.95, 0),
		Enum.Material.Metal,
		Build.bone
	)
	Build.part(
		parent,
		"Pennant",
		Vector3.new(4.85, 5.9, 0.13),
		frame * CFrame.new(0, 8.9, 0.21),
		Enum.Material.Fabric,
		bannerColor
	)
	for _, face in { -1, 1 } do
		Build.part(
			parent,
			"Pennant Crest",
			Vector3.new(1.1, 1.1, 0.1),
			frame * CFrame.new(0, 9.5, 0.21 + face * 0.09) * CFrame.Angles(0, 0, math.pi / 4),
			Enum.Material.Neon,
			island.accent
		)
	end
end

local function overlook(island: Ground.Island, parent: Folder, treeId: string)
	local floor = Ground.at(island, 0, 0.12, -85)
	local frame = island.frame * CFrame.new(0, 0.12, -85)
	local trim = island.accent:Lerp(Build.bone, 0.28)
	Build.disc(
		parent,
		"Lookout Terrace",
		floor - Vector3.yAxis * 0.27,
		16.4,
		0.54,
		Enum.Material.Marble,
		island.stone:Lerp(Build.bone, 0.31),
		true
	).CastShadow =
		false
	Build.ring(
		parent,
		"Lookout Seal",
		floor + Vector3.yAxis * 0.05,
		15.48,
		16,
		0.44,
		0.09,
		Enum.Material.Neon,
		trim
	)
	if treeId == "galaxy" or treeId == "constellation" or treeId == "solar" then
		local axis = frame * CFrame.new(0, 15.9, -4) * CFrame.Angles(0.18, 0.3, -0.21)
		local radius = if treeId == "solar" then 9.7 else 8.3
		Props.pier(parent, frame * CFrame.new(0, 0, -4), 10.1, 3.4)
		for index = 0, 17 do
			local alpha = index * math.pi / 9
			local beta = (index + 1) * math.pi / 9
			local a = axis:PointToWorldSpace(
				Vector3.new(radius * math.cos(alpha), radius * math.sin(alpha), 0)
			)
			local b = axis:PointToWorldSpace(
				Vector3.new(radius * math.cos(beta), radius * math.sin(beta), 0)
			)
			Build.stroke(parent, "Orrery Frame", a, b, 1.1, 0.82, Enum.Material.Metal, island.stone)
			Build.stroke(
				parent,
				"Orrery Inlay",
				a + frame.LookVector * 0.57,
				b + frame.LookVector * 0.57,
				0.29,
				0.19,
				Enum.Material.Neon,
				trim
			)
		end
		Ground.ball(parent, "Orrery Star", Vector3.one * 3.8, axis, Enum.Material.Neon, trim).Transparency =
			0.24
	elseif treeId == "nebula" or treeId == "comet" then
		for index = -2, 2 do
			local base = (frame * CFrame.new(index * 3.7, 0, -4 + math.abs(index) * 1.9)).Position
			Ground.crystal(
				island,
				base,
				31 - math.abs(index) * 5.6,
				3.7 - math.abs(index) * 0.5,
				frame.Rotation * CFrame.Angles(-0.12, index * 0.83, -index * 0.21)
			)
		end
	else
		local pose = frame * CFrame.new(0, 0, -3)
		Props.arch(parent, pose, 8.3, 12.5, 2.35, trim)
		for _, side in { -1, 1 } do
			Ground.crystal(
				island,
				(pose * CFrame.new(side * 12.6, 0, 2.5)).Position,
				16.4,
				2.6,
				pose.Rotation * CFrame.Angles(0.13, 0.81, side * 0.28)
			)
		end
	end
end

local function scree(island: Ground.Island, parent: Folder, at: Vector2, rng: Random)
	local frame = island.frame * CFrame.new(at.X, 0, at.Y)
	for index = 1, 4 do
		local x, z = rng:NextNumber(-3.2, 3.2), rng:NextNumber(-4, 4)
		local width, height = rng:NextNumber(2.3, 5.8), rng:NextNumber(0.9, 2.4)
		Build.wedge(
			parent,
			"Scattered Surface Facet",
			Vector3.new(width, height, width * 0.81),
			frame
				* CFrame.new(x, height * 0.27, z)
				* CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0.16),
			island.material,
			island.stone:Lerp(Build.bone, 0.24 + index * 0.07)
		)
	end
end

function Scenery.build(island: Ground.Island, treeId: string, seed: number)
	local parent = Build.folder(island.geometry, "Rim and Overlook")
	local rng = Random.new(seed + 4900)
	rim(island, parent)
	overlook(island, parent, treeId)
	for index, site in
		{
			Vector2.new(-41, 77),
			Vector2.new(40, 78),
			Vector2.new(-70, 65),
			Vector2.new(72, 64),
			Vector2.new(-96, 35),
			Vector2.new(-94, -28),
			Vector2.new(-58, -75),
			Vector2.new(-26, -86),
			Vector2.new(31, -83),
			Vector2.new(63, -65),
			Vector2.new(101, -8),
			Vector2.new(100, 16),
		}
	do
		-- Use narrow uprights on the east edge between the rim and the tree paving.
		if site.X >= 100 then
			pennants(island, parent, site.X, site.Y)
		else
			promontory(island, parent, site, rng:NextNumber(8.5, 16.7), index)
			local footing = site - site.Unit * 7
			scree(island, parent, footing, rng)
		end
	end
	for _, x in { -28, 28 } do
		pennants(island, parent, x, 76)
		Props.lantern(parent, Ground.at(island, x, 0, 62), island.accent, false)
	end
	for _, z in { 31, -8, -44 } do
		Props.lantern(parent, Ground.at(island, -9.7, 0, z), island.accent, false)
	end
end

return Scenery
