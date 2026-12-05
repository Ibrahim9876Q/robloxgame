--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local ActivityArt = require(script.Parent.Phase15ActivityArt)
local Visuals = require(script.Parent.PropVisuals)

local Lunar = {}
local REFINERY_SITE = Vector2.new(-32, 45)

local NODE_SITES = {
	Vector2.new(-69, 22),
	Vector2.new(-43, 22),
	Vector2.new(-28, 9),
	Vector2.new(-63, 2),
	Vector2.new(-44, -9),
	Vector2.new(-74, -21),
	Vector2.new(-25, -24),
	Vector2.new(-55, -36),
	Vector2.new(-32, -49),
	Vector2.new(-59, -58),
}

local function earthrise(island: Ground.Island)
	local parent = Build.model(island.geometry, "Earthrise", Enum.ModelStreamingMode.Persistent)
	local at = Ground.at(island, -54, 57, -239)
	local frame = CFrame.lookAt(at, Vector3.new(island.frame.X, at.Y, island.frame.Z))
	Visuals.place(parent, "earthrise", frame, {
		name = "Ocean Globe",
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(parent, "earthrise_land", frame, {
		name = "Continents and Polar Caps",
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(parent, "earthrise_clouds", frame, {
		name = "Cloud Bands",
		transparency = 0.26,
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(parent, "earthrise_limb", frame, {
		name = "Atmospheric Limb",
		material = Enum.Material.Neon,
		transparency = 0.94,
		floorWide = true,
		fallbackShape = "None",
	})
end

function Lunar.build(_ctx: Build.Context, world: Folder, island: Ground.Island)
	local moon = Build.model(world, "Moon", Enum.ModelStreamingMode.Persistent)
	local refinery = Ground.surface(island, REFINERY_SITE.X, REFINERY_SITE.Y)
	local frame = CFrame.lookAt(refinery, refinery + island.frame.ZVector)
	ActivityArt.lunarRefinery(island.geometry, frame)
	local housing = Build.part(
		island.geometry,
		"Refinery Housing Collider",
		Vector3.new(11, 5, 4),
		frame * CFrame.new(0, 2.5, 1),
		Enum.Material.Metal,
		Build.slate,
		true
	)
	housing.Transparency = 1
	housing.CastShadow = false
	-- The prompt sits in the approach, clear of the processing machinery.
	Build.anchor(moon, "Refinery", Vector3.one, frame * CFrame.new(0, 1.5, -6.5))
	for index, site in NODE_SITES do
		local at = Ground.surface(island, site.X, site.Y)
		Build.anchor(
			moon,
			"Node" .. index,
			Vector3.new(2, 0.4, 2),
			CFrame.new(at - Vector3.yAxis * 0.2)
		)
	end
	earthrise(island)
end

return Lunar
