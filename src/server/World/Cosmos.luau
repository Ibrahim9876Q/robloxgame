--!strict

local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Astral = require(script.Parent.AstralField)
local Aura = require(script.Parent.AuraShrine)
local Build = require(script.Parent.Build)
local Comet = require(script.Parent.CometReach)
local Constellation = require(script.Parent.ConstellationPeak)
local Courts = require(script.Parent.CosmosCourts)
local FloorPlazas = require(script.Parent.FloorPlazas)
local Ground = require(script.Parent.CosmosGround)
local Landscape = require(script.Parent.IslandLandscape)
local Lunar = require(script.Parent.LunarCrater)
local Paths = require(script.Parent.MapPaths)
local Nebula = require(script.Parent.NebulaDrift)
local Rift = require(script.Parent.Rift)
local Routes = require(script.Parent.Routes)
local RuneSanctum = require(script.Parent.RuneSanctum)
local Scenery = require(script.Parent.CosmosScenery)
local Solar = require(script.Parent.SolarArray)
local Starfall = require(script.Parent.StarfallIsle)
local Storm = require(script.Parent.StormSpire)
local Twilight = require(script.Parent.TwilightField)
local Void = require(script.Parent.VoidSingularity)

type Site = {
	id: Build.ZoneId,
	build: (Build.Context, Folder, Ground.Island) -> (),
	tree: Types.TreeId?,
	angle: number,
	distance: number,
	radius: number,
	spawn: Vector2,
	target: Vector2,
	info: { { id: string, x: number, z: number, targetX: number, targetZ: number } }?,
}

local Cosmos = {}

local sites: { Site } = {
	{
		id = "rune_sanctum",
		build = RuneSanctum.build,
		angle = -90,
		distance = 220,
		radius = 71,
		spawn = Vector2.new(0, 43),
		target = Vector2.new(-15, -5),
	},
	{
		id = "aura_shrine",
		build = Aura.build,
		angle = 180,
		distance = 212,
		radius = 66,
		spawn = Vector2.new(0, 35),
		target = Vector2.zero,
	},
	{
		id = "storm_spire",
		build = Storm.build,
		angle = -12,
		distance = 260,
		radius = 70,
		spawn = Vector2.new(0, 36),
		target = Vector2.new(0, 5),
	},
	{
		id = "starfall_isle",
		build = Starfall.build,
		tree = "galaxy",
		angle = -72,
		distance = 304,
		radius = 114,
		spawn = Vector2.new(-14, 67),
		target = Vector2.new(-43, 8),
		info = {
			{ id = "galaxy", x = -44, z = 29, targetX = -30, targetZ = 43 },
			{ id = "stars", x = -26, z = -23, targetX = -18, targetZ = -12 },
		},
	},
	{
		id = "twilight_field",
		build = Twilight.build,
		angle = -132,
		distance = 261,
		radius = 77,
		spawn = Vector2.new(0, 49),
		target = Vector2.new(0, -8),
	},
	{
		id = "lunar_crater",
		build = Lunar.build,
		tree = "lunar",
		angle = 168,
		distance = 300,
		radius = 112,
		spawn = Vector2.new(-14, 62),
		target = Vector2.new(-49, 18),
		info = { { id = "moon", x = -38, z = 42, targetX = -20, targetZ = 53 } },
	},
	{
		id = "comet_reach",
		build = Comet.build,
		tree = "comet",
		angle = 108,
		distance = 302,
		radius = 114,
		spawn = Vector2.new(-12, 64),
		target = Vector2.new(-52, 18),
		info = { { id = "comets", x = -49, z = 51, targetX = -22, targetZ = 62 } },
	},
	{
		id = "rift",
		build = Rift.build,
		angle = 48,
		distance = 258,
		radius = 68,
		spawn = Vector2.new(0, 39),
		target = Vector2.new(0, -20),
	},
	{
		id = "astral_field",
		build = Astral.build,
		angle = -163,
		distance = 247,
		radius = 88,
		spawn = Vector2.new(-11, 62),
		target = Vector2.new(0, 19),
	},
	{
		id = "solar_array",
		build = Solar.build,
		tree = "solar",
		angle = -91,
		distance = 282,
		radius = 116,
		spawn = Vector2.new(-14, 62),
		target = Vector2.new(-48, -13),
		info = { { id = "solar", x = -36, z = 27, targetX = -21, targetZ = 49 } },
	},
	{
		id = "nebula_drift",
		build = Nebula.build,
		tree = "nebula",
		angle = -19,
		distance = 283,
		radius = 115,
		spawn = Vector2.new(-14, 62),
		target = Vector2.new(-45, -14),
		info = { { id = "nebula", x = -38, z = 41, targetX = -18, targetZ = 56 } },
	},
	{
		id = "void_singularity",
		build = Void.build,
		tree = "void",
		angle = 53,
		distance = 275,
		radius = 114,
		spawn = Vector2.new(-14, 62),
		target = Vector2.new(-42, 2),
		info = { { id = "void", x = -33, z = 22, targetX = -26, targetZ = 40 } },
	},
	{
		id = "constellation_peak",
		build = Constellation.build,
		tree = "constellation",
		angle = 125,
		distance = 280,
		radius = 114,
		spawn = Vector2.new(-14, 68),
		target = Vector2.new(-46, -13),
		info = { { id = "constellation", x = -33, z = 31, targetX = -12, targetZ = 45 } },
	},
}

function Cosmos.build(ctx: Build.Context, world: Folder, floors: { Folder })
	local trees = Build.model(world, "Trees", Enum.ModelStreamingMode.Persistent)
	for index, site in sites do
		local zone = Build.zone(site.id)
		local level = FloorPlazas.levels[zone.floor]
		local parent = floors[zone.floor]
		local angle = math.rad(site.angle)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local center = level.center + direction * site.distance
		local island: Ground.Island = {
			geometry = Build.model(parent, site.id, Enum.ModelStreamingMode.Atomic),
			frame = CFrame.lookAt(center, center + direction),
			accent = zone.accent,
			stone = level.stone:Lerp(zone.accent, 0.14),
			material = level.material,
			radius = site.radius,
		}
		island.geometry:SetAttribute("Floor", zone.floor)
		local frame = island.frame
		Build.region(
			ctx,
			site.id,
			frame * CFrame.new(0, 27, 0),
			Vector3.new(site.radius * 2, 62, site.radius * 2)
		)
		Build.spawn(
			ctx,
			site.id,
			Ground.at(island, site.spawn.X, 0.12, site.spawn.Y),
			Ground.at(island, site.target.X, 0, site.target.Y)
		)
		Ground.build(island, 6029 + index * 1327)
		if zone.floor > 1 then
			Ground.markArrival(island)
		end
		if site.tree then
			Courts.build(island, trees, site.tree, zone.name)
			local tree = trees:FindFirstChild(site.tree)
			if tree then
				tree:SetAttribute("Floor", zone.floor)
			end
		end
		Paths.interior(island, site.id)
		site.build(ctx, world, island)
		if site.id == "starfall_isle" then
			local court = Vector2.new(-59, 73)
			RuneSanctum.altar(ctx, island, "prime", court, Vector2.new(-28, 73), -1)
		elseif site.id == "constellation_peak" then
			local court = Vector2.new(-58, 68)
			RuneSanctum.altar(ctx, island, "celestial", court, Vector2.new(-28, 68), -1)
		end
		if site.info then
			for _, board in site.info do
				Build.info(
					ctx,
					board.id,
					Ground.at(island, board.x, 0, board.z),
					Ground.at(island, board.targetX, 0, board.targetZ),
					island.accent
				)
			end
		end
		Routes.connect(ctx, parent, level.center, level.radius, island, site.id, level.color)
		if zone.floor > 1 then
			Landscape.build(ctx, island, site.id, zone.floor)
		else
			Scenery.build(island, zone.floor, index, nil)
		end
	end
end

return Cosmos
