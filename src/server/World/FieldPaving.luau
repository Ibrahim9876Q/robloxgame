--!strict

local Build = require(script.Parent.Build)

local FieldPaving = {}
local PHASE = math.pi / 8

local function tiles(parent: Instance, center: Vector3, width: number, id: string)
	local pitch = width / 6
	local pale = id == "pale_field"
	local astral = id == "astral_field"
	local light = if astral then Color3.fromRGB(130, 160, 178) else Color3.fromRGB(167, 126, 111)
	local dark = if astral then Color3.fromRGB(98, 129, 150) else Color3.fromRGB(131, 105, 111)
	for row = 0, 5 do
		for column = 0, 5 do
			local x = (column - 2.5) * pitch
			local z = (row - 2.5) * pitch
			if math.abs(x) + math.abs(z) <= width * 0.72 then
				local plot = CFrame.new(center + Vector3.new(x, -0.01, z))
				local tone = if (row + column) % 2 == 0 then light else dark
				local tile = Build.part(
					parent,
					"Honed Plot Tile",
					Vector3.new(pitch - 0.17, 0.11, pitch - 0.17),
					plot,
					if pale or astral then Enum.Material.Slate else Enum.Material.Sandstone,
					tone
				)
				if pale then
					tile.CanQuery = true
					tile.Transparency = 1
				end
			end
		end
	end
end

local function cornerPillars(
	parent: Instance,
	center: Vector3,
	half: number,
	accent: Color3,
	id: string
)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			-- Twilight's diagonal approach arrives at the northeast corner.
			if id == "twilight_field" and x == 1 and z == 1 then
				continue
			end
			local frame = CFrame.new(center + Vector3.new((half + 1.7) * x, 0, (half + 1.7) * z))
				* CFrame.Angles(0, math.pi / 4, 0)
			Build.part(
				parent,
				"Corner Foot",
				Vector3.new(3.1, 1.1, 3.1),
				frame * CFrame.new(0, 0.32, 0),
				Enum.Material.Basalt,
				Build.slate
			)
			Build.part(
				parent,
				"Corner Pillar",
				Vector3.new(1.9, 4.2, 1.9),
				frame * CFrame.new(0, 2.42, 0),
				Enum.Material.Slate,
				Build.ash
			)
			Build.part(
				parent,
				"Corner Capital",
				Vector3.new(2.45, 0.61, 2.45),
				frame * CFrame.new(0, 4.41, 0),
				Enum.Material.Basalt,
				Build.slate
			)
			Build.part(
				parent,
				"Plot Beacon",
				Vector3.new(1.5, 1.5, 1.5),
				frame * CFrame.new(0, 5.35, 0) * CFrame.Angles(0, 0, math.pi / 4),
				Enum.Material.Neon,
				accent
			)
		end
	end
end

function FieldPaving.decorate(
	parent: Instance,
	id: string,
	center: Vector3,
	width: number,
	accent: Color3
)
	tiles(parent, center, width, id)

	local half = width / 2
	local radius = (half - 1.24) / math.cos(PHASE)
	Build.ring(
		parent,
		"Basalt Curb",
		center + Vector3.yAxis * 0.17,
		radius + 0.35,
		8,
		2.75,
		0.59,
		Enum.Material.Basalt,
		if id == "pale_field" then Color3.fromRGB(20, 28, 46) else Build.slate,
		PHASE
	)
	if id ~= "pale_field" then
		cornerPillars(parent, center, half, accent, id)
	end
end

return FieldPaving
