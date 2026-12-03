--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Paths = require(script.Parent.MapPaths)
local Props = require(script.Parent.Props)
local TreePortal = require(script.Parent.TreePortal)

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
	local court = Build.anchor(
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
	TreePortal.build(
		parent,
		court,
		frame * CFrame.new(COURT_X, 0.08, ENTRY_Z) * CFrame.Angles(0, math.pi, 0)
	)
end

local function landing(island: Ground.Island, title: string, treeId: string)
	local parent = Build.model(island.geometry, "Landing Court", Enum.ModelStreamingMode.Persistent)
	local frame = island.frame
	Paths.pave(island, parent, Vector2.new(0, island.radius - 4), Vector2.new(0, 70), 22)
	Paths.pave(island, parent, Vector2.new(0, 70), Vector2.new(COURT_X, 70), 8)
	Paths.pave(island, parent, Vector2.new(COURT_X, 70), Vector2.new(COURT_X, 66), 8)
	Paths.pave(island, parent, Vector2.new(0, 70), Vector2.new(-11, 50), 8)
	Paths.pave(island, parent, Vector2.new(-11, 50), Vector2.new(-11, -61), 7)
	Paths.treeSpurs(island, parent, treeId)

	local litSide = if treeId == "galaxy" then -1 else 1
	for _, side in { -1, 1 } do
		local x = side * 13.8
		local glow = if treeId == "galaxy" then Color3.fromRGB(255, 229, 193) else island.accent
		Props.lantern(parent, Ground.at(island, side * 19, 0, 78), glow, side == litSide)
		Build.part(
			parent,
			"Arrival Sign Post",
			Vector3.new(1.8, 9.6, 1.8),
			frame * CFrame.new(x, 4.8, 76),
			Enum.Material.Basalt,
			Build.slate
		)
		Ground.crystal(
			island,
			Ground.at(island, if side < 0 then -20 else 23, 0, 79),
			12.6,
			2.85,
			frame.Rotation
		)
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
