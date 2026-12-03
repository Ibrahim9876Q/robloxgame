--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)

local Lunar = {}
local REGOLITH = Color3.fromRGB(154, 161, 177)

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
	local parent = Build.folder(island.geometry, "Earthrise")
	local at = Ground.at(island, -54, 57, -239)
	Ground.ball(
		parent,
		"Atmospheric Limb",
		Vector3.one * 73,
		CFrame.new(at),
		Enum.Material.Neon,
		Color3.fromRGB(100, 173, 255)
	).Transparency =
		0.86
	Ground.ball(
		parent,
		"Ocean Globe",
		Vector3.one * 68,
		CFrame.new(at),
		Enum.Material.SmoothPlastic,
		Color3.fromRGB(48, 111, 207)
	)
	local continents = {
		{ x = -0.38, y = 0.32, size = Vector2.new(13, 22), tilt = -0.26 },
		{ x = -0.23, y = -0.23, size = Vector2.new(9, 15), tilt = 0.44 },
		{ x = 0.4, y = 0.36, size = Vector2.new(22, 11), tilt = -0.14 },
		{ x = 0.23, y = -0.09, size = Vector2.new(11, 20), tilt = 0.31 },
		{ x = 0.60, y = -0.37, size = Vector2.new(10, 8), tilt = -0.4 },
	}
	local visible = CFrame.lookAt(at, island.frame.Position)
	for _, patch in continents do
		local normal = visible:VectorToWorldSpace(Vector3.new(patch.x, patch.y, -1).Unit)
		local center = at + normal * 33.3
		Ground.ball(
			parent,
			"Continent",
			Vector3.new(patch.size.X, patch.size.Y, 3.4),
			CFrame.lookAt(center, at) * CFrame.Angles(0, 0, patch.tilt),
			Enum.Material.SmoothPlastic,
			Color3.fromRGB(99, 183, 145)
		)
	end
	for _, y in { -0.54, 0.12, 0.61 } do
		local normal = visible:VectorToWorldSpace(Vector3.new(0.12, y, -1).Unit)
		local center = at + normal * 33.2
		Ground.ball(
			parent,
			"Cloud Bank",
			Vector3.new(25, 4, 2.9),
			CFrame.lookAt(center, at) * CFrame.Angles(0, 0, -0.37),
			Enum.Material.SmoothPlastic,
			Color3.fromRGB(213, 232, 254)
		).Transparency =
			0.26
	end
end

function Lunar.build(_ctx: Build.Context, world: Folder, island: Ground.Island)
	local moon = Build.model(world, "Moon", Enum.ModelStreamingMode.Persistent)
	for index, site in NODE_SITES do
		local at = Ground.at(island, site.X, 0, site.Y)
		Build.anchor(
			moon,
			"Node" .. index,
			Vector3.new(2, 0.4, 2),
			CFrame.new(at - Vector3.yAxis * 0.2)
		)
		Ground.crater(island, at, if index % 3 == 0 then 9.1 else 6.2, REGOLITH)
	end
	Ground.crater(island, Ground.at(island, -79, 0, -45), 12, REGOLITH)
	Ground.crater(island, Ground.at(island, -31, 0, 48), 11, REGOLITH)
	local rng = Random.new(8711)
	for index = 1, 16 do
		local z = -57 + index * 6.2
		local edge = math.sqrt(island.radius ^ 2 - z ^ 2)
		Props.rock(
			island.geometry,
			Ground.at(island, -edge + rng:NextNumber(8, 18), 0, z),
			rng:NextNumber(1.4, 3.6),
			rng
		)
	end
	earthrise(island)
end

return Lunar
