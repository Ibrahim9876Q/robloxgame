--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local World = script.Parent.Parent.World
local Budget = require(World.Budget)
local Build = require(World.Build)
local Cosmos = require(World.Cosmos)
local FloorPlazas = require(World.FloorPlazas)
local Landscape = require(World.IslandLandscape)
local Lighting = require(World.Lighting)
local PaleHollow = require(World.PaleHollow)
local SpawnMonument = require(World.SpawnMonument)
local Surfaces = require(World.Surfaces)

local WorldBuilder = {}
local staged: Folder? = nil
local published = false
local initialized = false
local autoSpawn = false
local buildStarted = 0

function WorldBuilder.buildGeometry(): Folder
	local world = Instance.new("Folder")
	world.Name = "World"
	local persistent = Enum.ModelStreamingMode.Persistent
	local context: Build.Context = {
		geometry = Build.folder(world, "Geometry"),
		fields = Build.model(world, "Fields", persistent),
		boards = Build.folder(world, "Boards"),
		pads = Build.model(world, "Pads", persistent),
		gates = Build.folder(world, "Gates"),
		zones = Build.model(world, "Zones", persistent),
		infoBoards = Build.folder(world, "InfoBoards"),
		runeAltars = Build.model(world, "RuneAltars", persistent),
		spawns = Build.model(world, "Spawns", persistent),
		lifts = Build.model(world, "Lifts", persistent),
	}

	local floors: { Folder } = {}
	for index, level in FloorPlazas.levels do
		local geometry = Build.folder(context.geometry, "Floor" .. index)
		geometry:SetAttribute("Floor", index)
		floors[index] = geometry
		FloorPlazas.build(context, geometry, index, level)
	end
	FloorPlazas.lift(context, floors, 1, 52, 137)
	FloorPlazas.lift(context, floors, 2, 163, -23)
	PaleHollow.build(context, world)
	Cosmos.build(context, world, floors)
	local atmosphere = Lighting.apply(world)
	SpawnMonument.build(floors[1], atmosphere)
	return world
end

function WorldBuilder.init()
	if initialized then
		return
	end

	initialized = true
	autoSpawn = Players.CharacterAutoLoads
	Players.CharacterAutoLoads = false
	buildStarted = os.clock()
	local world = WorldBuilder.buildGeometry()
	world:SetAttribute("GeometryBuildMs", math.round((os.clock() - buildStarted) * 1000))
	staged = world

	-- Remove the default template's competing floor and spawn point.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if
		baseplate
		and baseplate:IsA("BasePart")
		and baseplate.Size.X >= 256
		and baseplate.Size.Z >= 256
	then
		baseplate:Destroy()
	end
	local templateSpawn = Workspace:FindFirstChild("SpawnLocation")
	if templateSpawn and templateSpawn:IsA("SpawnLocation") then
		templateSpawn.Enabled = false
	end
end

function WorldBuilder.start()
	local world = staged
	if not world then
		return
	end
	staged = nil
	Landscape.build(world)
	if RunService:IsStudio() then
		Budget.audit(world)
	end
	local geometry = world:GetAttribute("GeometryBuildMs")
	world.Parent = Workspace
	local took = math.round((os.clock() - buildStarted) * 1000)
	world:SetAttribute("WorldBuildMs", took)
	print(
		`[WorldBuilder] Published {world:GetAttribute("GroundMode")} world in {took} ms (geometry {geometry}, decode {world:GetAttribute(
			"DecodeMs"
		)}, collision {world:GetAttribute("PhysicsMs")}, clearance {world:GetAttribute(
			"ClearanceMs"
		)}, decor {world:GetAttribute("DecorBuildMs")})`
	)
	if RunService:IsStudio() then
		Surfaces.audit()
	end
	Surfaces.release()
	published = true
end

function WorldBuilder.startSpawning()
	if not published or not autoSpawn then
		return
	end
	autoSpawn = false
	Players.CharacterAutoLoads = true
	for _, player in Players:GetPlayers() do
		if not player.Character then
			task.spawn(function()
				if player.Parent == Players and not player.Character then
					player:LoadCharacterAsync()
				end
			end)
		end
	end
end

return WorldBuilder
