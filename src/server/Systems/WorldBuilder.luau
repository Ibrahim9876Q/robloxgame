--!strict

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local World = script.Parent.Parent.World
local Ambience = require(World.Ambience)
local AstralField = require(World.AstralField)
local AuraShrine = require(World.AuraShrine)
local Build = require(World.Build)
local Cosmos = require(World.Cosmos)
local Lighting = require(World.Lighting)
local PaleHollow = require(World.PaleHollow)
local Rift = require(World.Rift)
local Routes = require(World.Routes)
local RuneSanctum = require(World.RuneSanctum)
local SpawnMonument = require(World.SpawnMonument)
local StormSpire = require(World.StormSpire)
local Surfaces = require(World.Surfaces)
local Terrain = require(World.Terrain)
local TwilightField = require(World.TwilightField)

local WorldBuilder = {}
local built = false

function WorldBuilder.init()
	if built then
		return
	end

	local world = Instance.new("Folder")
	world.Name = "World"
	local context: Build.Context = {
		geometry = Build.folder(world, "Geometry"),
		fields = Build.model(world, "Fields", Enum.ModelStreamingMode.Persistent),
		boards = Build.folder(world, "Boards"),
		pads = Build.model(world, "Pads", Enum.ModelStreamingMode.Persistent),
		gates = Build.folder(world, "Gates"),
		zones = Build.model(world, "Zones", Enum.ModelStreamingMode.Persistent),
	}

	Terrain.build()
	Routes.build(context)
	PaleHollow.build(context, world)
	RuneSanctum.build(context)
	AuraShrine.build(context)
	StormSpire.build(context)
	TwilightField.build(context)
	local atmosphere = Lighting.apply(world)
	Rift.build(context, atmosphere)
	AstralField.build(context, atmosphere)
	SpawnMonument.build(context.geometry, atmosphere)
	-- The existing cliff ambience only applies to the original zone gates.
	Ambience.build(context, atmosphere)
	Cosmos.build(context, world)
	Surfaces.clearTerrain()

	-- The Baseplate template's floor and extra spawn would otherwise survive a Rojo sync.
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
