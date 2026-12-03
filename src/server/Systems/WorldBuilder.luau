--!strict

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local World = script.Parent.Parent.World
local Budget = require(World.Budget)
local Build = require(World.Build)
local Cosmos = require(World.Cosmos)
local FloorPlazas = require(World.FloorPlazas)
local Lighting = require(World.Lighting)
local PaleHollow = require(World.PaleHollow)
local SpawnMonument = require(World.SpawnMonument)
local Surfaces = require(World.Surfaces)

local WorldBuilder = {}
local built = false

function WorldBuilder.init()
	if built then
		return
	end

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
	Surfaces.clearTerrain()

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
	if RunService:IsStudio() then
		Budget.audit(world)
	end
	world.Parent = Workspace
	built = true
end

function WorldBuilder.start()
	if RunService:IsStudio() then
		Surfaces.audit()
	end
	Surfaces.release()
end

return WorldBuilder
