--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Paths = require(script.Parent.MapPaths)
local PlazaFinish = require(script.Parent.PlazaFinish)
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

local function treeCourt(island: Ground.Island, trees: Model, treeId: string, floor: number)
	local parent = Build.folder(island.geometry, "Upgrade Court")
	local frame = island.frame
	PlazaFinish.deck(
		parent,
		"Court Floor",
		frame * CFrame.new(COURT_X, COURT_TOP - 0.34, COURT_CENTER_Z),
		Vector3.new(COURT_WIDTH, 0.6, COURT_LENGTH),
		island.accent
	)
	-- Grid 0,0 is nearest the bridge.
	local court = Build.anchor(
		trees,
		treeId,
		Vector3.new(COURT_WIDTH, 1, COURT_LENGTH),
		frame * CFrame.new(COURT_X, COURT_TOP - 0.5, TREE_Z)
	)
	if floor ~= 2 then
		TreePortal.build(
			parent,
			court,
			frame * CFrame.new(COURT_X, 0.08, ENTRY_Z) * CFrame.Angles(0, math.pi, 0)
		)
	end
end

function Courts.build(island: Ground.Island, trees: Model, treeId: string, floor: number)
	treeCourt(island, trees, treeId, floor)
	local anchor = trees:FindFirstChild(treeId)
	assert(anchor, treeId):SetAttribute("Floor", floor)
	local parent =
		Build.model(island.geometry, "Tree Court Approach", Enum.ModelStreamingMode.Persistent)
	Paths.pave(island, parent, Vector2.new(0, 57), Vector2.new(0, -46), 10)
	Paths.pave(island, parent, Vector2.new(7, 68), Vector2.new(COURT_X + 3.5, 68), 7)
end

return Courts
