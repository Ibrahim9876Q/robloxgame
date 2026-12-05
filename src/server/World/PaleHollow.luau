--!strict

local Rebirth = require(game:GetService("ReplicatedStorage").Shared.Config.Rebirth)

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Layout = require(script.Parent.Layout)
local Masonry = require(script.Parent.Masonry)
local Paths = require(script.Parent.MapPaths)
local PlazaFinish = require(script.Parent.PlazaFinish)
local Props = require(script.Parent.Props)
local Routes = require(script.Parent.Routes)

local PaleHollow = {}
local PALE = Layout.district("pale_hollow")
local PINK = PALE.accent2
local WARM = Color3.fromRGB(255, 204, 157)

PaleHollow.arrival = Vector3.new(PALE.spawn.X, 0.41, PALE.spawn.Y)

local function civicBoards(ctx: Build.Context, parent: Instance)
	Build.placeBoard(ctx.boards, "Rebirth", Rebirth.accent)
	for _, name in { "EssenceUpgrades", "Ascend", "AscensionUpgrades", "Classes", "Achievements" } do
		Build.placeBoard(
			ctx.boards,
			name,
			if name == "Classes" or name == "Achievements" then PINK else PALE.accent
		)
	end
	for _, name in { "essence", "upgrades", "ascension", "classes", "teleport" } do
		Build.info(ctx, name, if name == "classes" then PINK else PALE.accent)
	end

	PlazaFinish.boardCourt(parent, "Achievements", 44, 22, PINK)
	PlazaFinish.boardCourt(parent, "floor1", 32, 19, PALE.accent)
	PlazaFinish.boardCourt(parent, "teleport", 20, 19, Color3.fromRGB(101, 229, 206))
	local ascension = Layout.boardSites().AscensionUpgrades.foot.Position
	local eastCourt = CFrame.lookAlong(ascension, -Vector3.xAxis)
	PlazaFinish.court(
		parent,
		"AscensionUpgrades Plaza",
		eastCourt * CFrame.new(0, 0, -5.5),
		29,
		17,
		PALE.accent
	)
	local classes = Layout.boardSites().Classes.foot * CFrame.new(-14, 0, -6)
	PlazaFinish.court(parent, "Classes and Auras Plaza", classes, 58, 19, PINK)
	for _, side in { -1, 1 } do
		local name = if side < 0 then "EssenceUpgrades" else "Ascend"
		local foot = Layout.boardSites()[name].foot.Position
		local spot = CFrame.lookAlong(foot, -side * Vector3.xAxis) * CFrame.new(-side * 13, 0, -8)
		PlazaFinish.court(
			parent,
			name .. " Court",
			spot,
			56,
			20,
			if side < 0 then PALE.accent else PINK
		)
	end
end

function PaleHollow.build(ctx: Build.Context, world: Folder)
	local floor = assert(ctx.geometry:FindFirstChild("Floor1"), "Missing Pale Hollow floor")
	local parent = Build.model(floor, "Pale Hollow", Enum.ModelStreamingMode.Persistent)
	parent:SetAttribute("Floor", 1)
	local island: Ground.Island = {
		geometry = parent,
		frame = PALE.frame,
		accent = PALE.accent,
		stone = PALE.stone,
		material = PALE.material,
		radius = PALE.radius,
	}
	local arrival = PaleHollow.arrival
	local approach = Vector3.new(arrival.X, 0, arrival.Z)
	Masonry.field(ctx, parent, "pale_field", Vector3.yAxis * 0.18, 92)
	Build.region(ctx, "pale_hollow", CFrame.new(0, 22, 0), Vector3.new(209, 66, 222))
	Build.spawn(ctx, "pale_hollow", arrival, Vector3.zero)
	Routes.sign(ctx, "pale_hollow")
	PlazaFinish.court(parent, "Spawn Plaza", CFrame.new(approach), 50, 24, PINK)
	Paths.pave(island, parent, Vector2.new(0, 69), Vector2.new(0, 46.5), 13)
	Paths.pave(island, parent, Vector2.new(0, -49), Vector2.new(0, -96), 13)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(8, 0.5, 8)
	spawn.CFrame = CFrame.lookAt(arrival, Vector3.yAxis * arrival.Y)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.CanQuery = false
	spawn.CastShadow = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = world

	Props.arrivalSeal(parent, approach + Vector3.yAxis * 0.29, PALE.accent)
	for _, side in { -1, 1 } do
		Props.lantern(parent, approach + Vector3.new(17 * side, 0.21, -6), WARM, true)
	end

	civicBoards(ctx, parent)
end

return PaleHollow
