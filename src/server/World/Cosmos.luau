--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)
local Bridges = require(script.Parent.CosmosBridges)
local Ground = require(script.Parent.CosmosGround)
local Courts = require(script.Parent.CosmosCourts)
local IslandLighting = require(script.Parent.CosmosLighting)
local Scenery = require(script.Parent.CosmosScenery)
local Comet = require(script.Parent.CometReach)
local Constellation = require(script.Parent.ConstellationPeak)
local Lunar = require(script.Parent.LunarCrater)
local Nebula = require(script.Parent.NebulaDrift)
local Solar = require(script.Parent.SolarArray)
local Starfall = require(script.Parent.StarfallIsle)
local Void = require(script.Parent.VoidSingularity)

type Site = {
	zone: Types.ZoneId,
	tree: Types.TreeId,
	angle: number,
	distance: number,
	height: number,
	radius: number,
	regionTurn: number?,
	stone: Color3,
	material: Enum.Material,
	lightScale: number?,
	build: (Build.Context, Folder, Ground.Island) -> (),
}

local Cosmos = {}

-- Bearings fan out through the gaps between the four gated roads. The north gap
-- between Starfall and Constellation keeps the Rift and Astral stair entirely clear.
local SITES: { Site } = {
	{
		zone = "starfall_isle",
		tree = "galaxy",
		angle = -60,
		distance = 438,
		height = 56,
		radius = 111,
		stone = Color3.fromRGB(126, 118, 105),
		material = Enum.Material.Slate,
		lightScale = 0.55,
		build = Starfall.build,
	},
	{
		zone = "lunar_crater",
		tree = "lunar",
		angle = -24,
		distance = 448,
		height = 76,
		radius = 109,
		stone = Color3.fromRGB(150, 157, 172),
		material = Enum.Material.Sandstone,
		lightScale = 0.68,
		build = Lunar.build,
	},
	{
		zone = "nebula_drift",
		tree = "nebula",
		angle = 28,
		distance = 440,
		height = 96,
		radius = 114,
		regionTurn = 18,
		stone = Color3.fromRGB(157, 119, 170),
		material = Enum.Material.Limestone,
		build = Nebula.build,
	},
	{
		zone = "comet_reach",
		tree = "comet",
		angle = 64,
		distance = 450,
		height = 115,
		radius = 112,
		stone = Color3.fromRGB(143, 181, 213),
		material = Enum.Material.Glacier,
		build = Comet.build,
	},
	{
		zone = "solar_array",
		tree = "solar",
		angle = 116,
		distance = 443,
		height = 134,
		radius = 115,
		regionTurn = 18,
		stone = Color3.fromRGB(181, 143, 103),
		material = Enum.Material.Sandstone,
		build = Solar.build,
	},
	{
		zone = "void_singularity",
		tree = "void",
		angle = 153,
		distance = 448,
		height = 105,
		radius = 113,
		stone = Color3.fromRGB(136, 121, 162),
		material = Enum.Material.Limestone,
		build = Void.build,
	},
	{
		zone = "constellation_peak",
		tree = "constellation",
		angle = 219,
		distance = 445,
		height = 138,
		radius = 114,
		stone = Color3.fromRGB(136, 167, 190),
		material = Enum.Material.Marble,
		build = Constellation.build,
	},
}

function Cosmos.build(ctx: Build.Context, world: Folder)
	local islands = Build.folder(ctx.geometry, "Space Islands")
	local bridges = Build.folder(ctx.geometry, "Light Bridges")
	local trees = Build.model(world, "Trees", Enum.ModelStreamingMode.Persistent)
	for index, site in SITES do
		local angle = math.rad(site.angle)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local center = direction * site.distance + Vector3.yAxis * site.height
		local frame = CFrame.lookAt(center, center + direction)
		local definition = Build.zone(site.zone)
		local island: Ground.Island = {
			geometry = Build.model(islands, site.zone, Enum.ModelStreamingMode.Default),
			frame = frame,
			accent = definition.accent,
			stone = site.stone,
			material = site.material,
			radius = site.radius,
		}
		-- Align the region's corners away from the nearest neighboring island.
		local regionFrame = frame * CFrame.Angles(0, -math.rad(site.regionTurn or 0), 0)
		Build.anchor(
			ctx.zones,
			site.zone,
			Vector3.new(site.radius * 2, 62, site.radius * 2),
			regionFrame * CFrame.new(0, 27, 0)
		)
		local seed = 6029 + index * 1327
		Ground.build(island, seed)
		Courts.build(island, trees, site.tree, definition.name)
		Scenery.build(island, site.tree, seed)
		IslandLighting.build(island, site.lightScale or 1)
		site.build(ctx, world, island)
		Bridges.build(ctx, bridges, island, definition)
	end
end

return Cosmos
