--!strict

local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Astral = require(script.Parent.AstralField)
local Aura = require(script.Parent.AuraShrine)
local Build = require(script.Parent.Build)
local Comet = require(script.Parent.CometReach)
local Constellation = require(script.Parent.ConstellationPeak)
local Courts = require(script.Parent.CosmosCourts)
local Ground = require(script.Parent.CosmosGround)
local FloorPlazas = require(script.Parent.FloorPlazas)
local Layout = require(script.Parent.Layout)
local Mountain = require(script.Parent.FloorTwoLayout)
local MountainRoutes = require(script.Parent.MountainRoutes)
local Lunar = require(script.Parent.LunarCrater)
local Nebula = require(script.Parent.NebulaDrift)
local Paths = require(script.Parent.MapPaths)
local Rift = require(script.Parent.Rift)
local Routes = require(script.Parent.Routes)
local RuneSanctum = require(script.Parent.RuneSanctum)
local Solar = require(script.Parent.SolarArray)
local Starfall = require(script.Parent.StarfallIsle)
local Storm = require(script.Parent.StormSpire)
local Twilight = require(script.Parent.TwilightField)
local Void = require(script.Parent.VoidSingularity)

type Site = {
	id: Build.ZoneId,
	build: (Build.Context, Folder, Ground.Island) -> (),
	tree: Types.TreeId?,
	info: { string }?,
}

local Cosmos = {}
local sites: { Site } = {
	{ id = "rune_sanctum", build = RuneSanctum.build },
	{ id = "aura_shrine", build = Aura.build },
	{ id = "storm_spire", build = Storm.build },
	{ id = "starfall_isle", build = Starfall.build, tree = "galaxy", info = { "galaxy", "stars" } },
	{ id = "twilight_field", build = Twilight.build },
	{ id = "lunar_crater", build = Lunar.build, tree = "lunar", info = { "moon" } },
	{ id = "comet_reach", build = Comet.build, tree = "comet", info = { "comets" } },
	{ id = "rift", build = Rift.build },
	{ id = "astral_field", build = Astral.build },
	{ id = "solar_array", build = Solar.build, tree = "solar", info = { "solar" } },
	{ id = "nebula_drift", build = Nebula.build, tree = "nebula", info = { "nebula" } },
	{ id = "void_singularity", build = Void.build, tree = "void", info = { "void" } },
	{
		id = "constellation_peak",
		build = Constellation.build,
		tree = "constellation",
		info = { "constellation" },
	},
}

local function interior(island: Ground.Island, id: Build.ZoneId)
	local from = Vector2.new(0, 57)
	local to: Vector2
	if id == "rune_sanctum" or id == "aura_shrine" then
		from, to = Vector2.new(0, 40), Vector2.new(0, 13)
	elseif id == "astral_field" then
		to = Vector2.new(0, 20)
	elseif id == "storm_spire" then
		to = Vector2.new(0, 18)
	else
		to = Vector2.new(0, 15)
	end
	Paths.pave(island, island.geometry, from, to, 10)
end

function Cosmos.build(ctx: Build.Context, world: Folder, floors: { Folder })
	Build.publishIslands(world)
	MountainRoutes.build(floors[Mountain.floor])
	local trees = Build.model(world, "Trees", Enum.ModelStreamingMode.Persistent)
	FloorPlazas.treePortal(floors[Mountain.floor], trees)
	for _, site in sites do
		local district = Layout.district(site.id)
		local parent = floors[district.floor]
		local island: Ground.Island = {
			geometry = Build.model(parent, site.id, Enum.ModelStreamingMode.Persistent),
			frame = district.frame,
			accent = district.accent,
			stone = district.stone,
			material = district.material,
			radius = district.radius,
		}
		island.geometry:SetAttribute("Floor", district.floor)
		Build.region(
			ctx,
			site.id,
			island.frame * CFrame.new(0, 25, 0),
			Vector3.new(island.radius * 2, 74, island.radius * 2)
		)
		Build.spawn(
			ctx,
			site.id,
			Ground.at(island, district.spawn.X, 0, district.spawn.Y),
			Ground.at(island, district.target.X, 0, district.target.Y)
		)
		if district.floor == Mountain.floor then
			if site.id ~= "twilight_field" then
				Routes.sign(ctx, site.id)
			end
		else
			Routes.connect(ctx, parent, district, site.id)
		end
		if site.tree then
			Courts.build(island, trees, site.tree, district.floor)
		elseif site.id ~= "twilight_field" then
			interior(island, site.id)
		end
		site.build(ctx, world, island)
		if site.id == "constellation_peak" then
			RuneSanctum.altar(ctx, island, "celestial", Vector2.new(-58, 68), Vector2.new(-28, 68))
		end
		if site.info then
			for _, name in site.info do
				Build.info(ctx, name, district.accent)
			end
		end
	end
end

return Cosmos
