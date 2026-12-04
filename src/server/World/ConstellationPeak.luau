--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Visuals = require(script.Parent.PropVisuals)

local Constellation = {}
local GEM = Color3.fromRGB(139, 178, 255)
local PAD_IDLE = Color3.fromRGB(79, 106, 156)

function Constellation.build(_ctx: Build.Context, world: Folder, island: Ground.Island)
	local center = Ground.at(island, -46, 0.19, -13)
	local floor = Build.disc(
		island.geometry,
		"Star Map Floor",
		center - Vector3.yAxis * 0.22,
		34.25,
		0.44,
		Enum.Material.Slate,
		Color3.fromRGB(86, 117, 158),
		true
	)
	local frame = CFrame.new(center) * island.frame.Rotation
	Visuals.walkSurface(floor, "star_map", frame)
	Visuals.place(island.geometry, "star_map_inlay", frame, {
		name = "Celestial Meridian",
		color = GEM,
		material = Enum.Material.Neon,
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(island.geometry, "observatory", frame, {
		name = "Observatory Ribs and Crown",
		floorWide = true,
		fallbackShape = "None",
	})
	Visuals.place(island.geometry, "observatory_shell", frame, {
		name = "Observatory Dome",
		color = Color3.fromRGB(95, 142, 213),
		material = Enum.Material.Glass,
		transparency = 0.87,
		doubleSided = true,
		floorWide = true,
		fallbackShape = "None",
	})

	local pads = Build.model(world, "Constellation", Enum.ModelStreamingMode.Persistent)
	for index = 1, 9 do
		local row = math.floor((index - 1) / 3)
		local column = (index - 1) % 3
		local at = Ground.at(island, -46 + (column - 1) * 15, 0.19, -13 + (1 - row) * 15)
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
		local plate = Build.disc(
			island.geometry,
			"Star Pad Plate",
			at + Vector3.yAxis * 0.045,
			4.7,
			0.16,
			Enum.Material.Metal,
			island.stone,
			true
		)
		local padFrame = CFrame.new(at + Vector3.yAxis * 0.125) * island.frame.Rotation
		Visuals.walkSurface(plate, "star_pad", padFrame)
		Visuals.place(island.geometry, "star_pad_inlay", padFrame, {
			name = "Pad Setting",
			color = GEM,
			material = Enum.Material.Neon,
			fallbackShape = "None",
		})
		Visuals.place(anchor, "pad_lens", CFrame.new(at + Vector3.yAxis * 0.145), {
			name = "Inset",
			scale = Vector3.new(3.91, 1, 3.91),
			color = PAD_IDLE,
			material = Enum.Material.Neon,
			transparency = 0.54,
			fallbackShape = "None",
		})
	end
end

return Constellation
