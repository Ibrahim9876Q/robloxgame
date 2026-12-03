--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)

local Constellation = {}
local GEM = Color3.fromRGB(139, 178, 255)
local PAD_IDLE = Color3.fromRGB(79, 106, 156)

local function observatory(island: Ground.Island, center: Vector3)
	local radius = 34
	local shell = Ground.ball(
		island.geometry,
		"Observatory Dome",
		Vector3.one * (radius * 2),
		CFrame.new(center - Vector3.yAxis * 0.65),
		Enum.Material.Glass,
		Color3.fromRGB(95, 142, 213)
	)
	shell.Transparency = 0.87
	-- Six structural meridians make the slotted dome legible from below.
	for meridian = 0, 5 do
		local angle = meridian * math.pi / 3 + math.pi / 6
		local radial =
			island.frame:VectorToWorldSpace(Vector3.new(math.cos(angle), 0, math.sin(angle)))
		local from = center + radial * radius
		for section = 1, 8 do
			local latitude = section * math.pi / 16
			local to = center
				+ radial * (math.cos(latitude) * radius)
				+ Vector3.yAxis * (math.sin(latitude) * radius)
			Build.stroke(
				island.geometry,
				"Observatory Rib",
				from,
				to,
				0.83,
				0.42,
				Enum.Material.Metal,
				island.stone:Lerp(GEM, 0.56)
			)
			from = to
		end
	end
	Build.ring(
		island.geometry,
		"Observatory Crown",
		center + Vector3.yAxis * 30,
		14.7,
		24,
		0.49,
		0.18,
		Enum.Material.Neon,
		island.accent
	)
end

function Constellation.build(_ctx: Build.Context, world: Folder, island: Ground.Island)
	local center = Ground.at(island, -46, 0.19, -13)
	Build.disc(
		island.geometry,
		"Star Map Floor",
		center - Vector3.yAxis * 0.22,
		34.25,
		0.44,
		Enum.Material.Slate,
		Color3.fromRGB(86, 117, 158),
		true
	)
	Ground.activityRing(island, "Celestial Meridian", center, 33.45)
	Build.ring(
		island.geometry,
		"Coordinate Ring",
		center + Vector3.yAxis * 0.07,
		24,
		24,
		0.25,
		0.09,
		Enum.Material.Metal,
		GEM
	)
	observatory(island, center)

	local pads = Build.model(world, "Constellation", Enum.ModelStreamingMode.Persistent)
	local positions: { Vector3 } = {}
	for index = 1, 9 do
		local row = math.floor((index - 1) / 3)
		local column = (index - 1) % 3
		local at = Ground.at(island, -46 + (column - 1) * 15, 0.19, -13 + (1 - row) * 15)
		positions[index] = at
		local anchor = Build.disc(
			pads,
			"Pad" .. index,
			at - Vector3.yAxis * 0.03,
			4.45,
			0.2,
			Enum.Material.Neon,
			PAD_IDLE
		)
		anchor.Transparency = 1
		Build.disc(
			island.geometry,
			"Star Pad Plate",
			at + Vector3.yAxis * 0.045,
			4.7,
			0.16,
			Enum.Material.Metal,
			island.stone,
			true
		)
		local inset = Build.disc(
			anchor,
			"Inset",
			at + Vector3.yAxis * 0.145,
			3.91,
			0.025,
			Enum.Material.Neon,
			PAD_IDLE
		)
		inset.Transparency = 0.54
		Build.ring(
			island.geometry,
			"Pad Setting",
			at + Vector3.yAxis * 0.14,
			4.3,
			8,
			0.21,
			0.08,
			Enum.Material.Neon,
			GEM
		)
	end
	local lines =
		{ { 1, 2 }, { 2, 3 }, { 1, 5 }, { 3, 5 }, { 4, 6 }, { 5, 7 }, { 5, 9 }, { 7, 8 }, { 8, 9 } }
	for _, link in lines do
		Build.stroke(
			island.geometry,
			"Star Chart Link",
			positions[link[1]] + Vector3.yAxis * 0.056,
			positions[link[2]] + Vector3.yAxis * 0.056,
			0.24,
			0.07,
			Enum.Material.Neon,
			GEM
		).Transparency =
			0.38
	end
end

return Constellation
