--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)

local Courts = {}
local TREE_Z = 39
local COURT_X = 43
local COURT_TOP = 0.16
local ENTRY_Z = 54
local SPACING = Config.Space.TREE_TILE_SPACING
local TILE = Config.Space.TREE_TILE_SIZE
local COURT_WIDTH = SPACING.X * 6 + TILE.X + 4
local COURT_LENGTH = SPACING.Y * 6 + TILE.Y + 6
local COURT_CENTER_Z = TREE_Z - SPACING.Y * 3

local function walkway(
	island: Ground.Island,
	parent: Instance,
	from: Vector2,
	to: Vector2,
	width: number
)
	local start = Ground.at(island, from.X, 0.075, from.Y)
	local finish = Ground.at(island, to.X, 0.075, to.Y)
	local frame = CFrame.lookAt(start:Lerp(finish, 0.5), finish)
	local distance = (finish - start).Magnitude
	local stone = island.stone:Lerp(Build.bone, 0.19)
	Build.part(
		parent,
		"Processional Paving",
		Vector3.new(width, 0.54, distance),
		frame * CFrame.new(0, -0.27, 0),
		Enum.Material.Limestone,
		stone,
		true
	).CastShadow =
		false
	for _, sign in { -1, 1 } do
		local x = sign * (width / 2 - 0.46)
		Build.part(
			parent,
			"Path Inset",
			Vector3.new(0.28, 0.08, distance),
			frame * CFrame.new(x, 0.046, 0),
			Enum.Material.Neon,
			island.accent:Lerp(stone, 0.34)
		).Transparency =
			0.16
	end
	local count = math.floor(distance / 18)
	for index = 1, count - 1 do
		local z = (index / count - 0.5) * distance
		Build.part(
			parent,
			"Transverse Joint",
			Vector3.new(width - 1.65, 0.05, 0.16),
			frame * CFrame.new(0, 0.046, z),
			Enum.Material.Metal,
			island.stone:Lerp(Build.slate, 0.24)
		)
	end
end

local function treeCourt(island: Ground.Island, trees: Model, treeId: string)
	local parent = Build.folder(island.geometry, "Upgrade Court")
	local frame = island.frame
	Build.part(
		parent,
		"Court Floor",
		Vector3.new(COURT_WIDTH, 0.6, COURT_LENGTH),
		frame * CFrame.new(COURT_X, COURT_TOP - 0.34, COURT_CENTER_Z),
		island.material,
		island.stone:Lerp(Build.bone, 0.18),
		true
	).CastShadow =
		false
	-- Grid 0,0 is nearest the bridge. The paving finish and the tree anchor share a plane.
	Build.anchor(
		trees,
		treeId,
		Vector3.new(COURT_WIDTH, 1, COURT_LENGTH),
		frame * CFrame.new(COURT_X, COURT_TOP - 0.5, TREE_Z)
	)
	local pitch = COURT_WIDTH / 6
	for column = 0, 5 do
		local x = (column - 2.5) * pitch
		local stone = island.stone:Lerp(Build.bone, if column % 2 == 0 then 0.29 else 0.13)
		Build.part(
			parent,
			"Pearl Paving",
			Vector3.new(pitch - 0.26, 0.06, COURT_LENGTH - 0.25),
			frame * CFrame.new(COURT_X + x, COURT_TOP - 0.03, COURT_CENTER_Z),
			island.material,
			stone
		)
	end

	local borderHalfWidth = COURT_WIDTH / 2 - 0.75
	local front = COURT_CENTER_Z + COURT_LENGTH / 2 - 0.75
	local back = COURT_CENTER_Z - COURT_LENGTH / 2 + 0.75
	local lineY = COURT_TOP + 0.045
	for _, side in { -1, 1 } do
		local x = COURT_X + side * borderHalfWidth
		Build.stroke(
			parent,
			"Court Border",
			Ground.at(island, x, lineY, front),
			Ground.at(island, x, lineY, back),
			0.39,
			0.1,
			Enum.Material.Neon,
			island.accent
		)
		Build.stroke(
			parent,
			"Court Entrance Inlay",
			Ground.at(island, x, lineY, front),
			Ground.at(island, COURT_X + side * 8.5, lineY, front),
			0.39,
			0.1,
			Enum.Material.Neon,
			island.accent
		)
		local foot = frame * CFrame.new(COURT_X + side * 12.5, 0.075, ENTRY_Z)
		Props.pier(parent, foot, 8.8, 1.42)
		Build.part(
			parent,
			"Court Entry Beacon",
			Vector3.new(0.72, 1.2, 0.72),
			foot * CFrame.new(0, 9.42, 0) * CFrame.Angles(0, math.pi / 4, 0),
			Enum.Material.Neon,
			island.accent
		)
	end
	Build.stroke(
		parent,
		"Court Border",
		Ground.at(island, COURT_X - borderHalfWidth, lineY, back),
		Ground.at(island, COURT_X + borderHalfWidth, lineY, back),
		0.39,
		0.1,
		Enum.Material.Neon,
		island.accent
	)
	Build.sign(
		parent,
		"Tree Court Sign",
		frame * CFrame.new(COURT_X, 8.8, ENTRY_Z) * CFrame.Angles(0, math.pi, 0),
		24,
		3.15,
		"Upgrade Tree",
		island.accent
	)
end

local function landing(island: Ground.Island, title: string, treeId: string)
	local parent = Build.folder(island.geometry, "Landing Court")
	local frame = island.frame
	walkway(island, parent, Vector2.new(0, island.radius - 1), Vector2.new(0, 68), 30)
	walkway(island, parent, Vector2.new(-44, ENTRY_Z), Vector2.new(COURT_X + 5, ENTRY_Z), 10)
	walkway(island, parent, Vector2.new(-14, 49), Vector2.new(-14, -67), 7)

	local litSide = if treeId == "galaxy" then -1 else 1
	for _, side in { -1, 1 } do
		local x = side * 15.5
		local glow = if treeId == "galaxy" then Color3.fromRGB(255, 229, 193) else island.accent
		Props.lantern(parent, Ground.at(island, side * 17.2, 0, 64), glow, side == litSide)
		Props.pier(parent, frame * CFrame.new(x, 0, 76), 9.6, 1.85)
		Ground.crystal(island, Ground.at(island, side * 23, 0, 73), 12.6, 2.85, frame.Rotation)
	end
	Build.sign(
		parent,
		"Arrival Sign",
		frame * CFrame.new(0, 10.55, 76) * CFrame.Angles(0, math.pi, 0),
		32,
		4.25,
		title,
		island.accent
	)
end

function Courts.build(island: Ground.Island, trees: Model, treeId: string, title: string)
	treeCourt(island, trees, treeId)
	landing(island, title, treeId)
end

return Courts
