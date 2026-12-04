--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Visuals = require(script.Parent.PropVisuals)

local Lunar = {}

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
