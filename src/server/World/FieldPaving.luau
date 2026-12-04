--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)

local FieldPaving = {}
local PHASE = math.pi / 8
local ASTRAL = Color3.fromRGB(188, 238, 255)
local DUSK = Color3.fromRGB(164, 112, 246)

local function tiles(parent: Instance, center: Vector3, width: number, id: string)
	local pitch = width / 6
	local pale = id == "pale_field"
	local astral = id == "astral_field"
	local light = if pale
		then Color3.fromRGB(161, 142, 145)
		elseif astral then Color3.fromRGB(130, 160, 178)
		else Color3.fromRGB(167, 126, 111)
	local dark = if pale
		then Color3.fromRGB(128, 113, 128)
		elseif astral then Color3.fromRGB(98, 129, 150)
		else Color3.fromRGB(131, 105, 111)
	for row = 0, 5 do
		for column = 0, 5 do
			local x = (column - 2.5) * pitch
			local z = (row - 2.5) * pitch
			if math.abs(x) + math.abs(z) <= width * 0.72 then
				local plot = CFrame.new(center + Vector3.new(x, -0.01, z))
				local tone = if (row + column) % 2 == 0 then light else dark
				Build.part(
					parent,
					"Honed Plot Tile",
					Vector3.new(pitch - 0.17, 0.11, pitch - 0.17),
					plot,
					if pale
						then Enum.Material.Limestone
						elseif astral then Enum.Material.Slate
						else Enum.Material.Sandstone,
					tone
				)
				if
					astral
					and (row * 11 + column * 7) % 5 < 2
					and math.abs(x) + math.abs(z) > 15
				then
					local star = plot
						* CFrame.new(pitch * 0.24, 0.072, -pitch * 0.22)
						* CFrame.Angles(0, math.pi / 4, 0)
					Build.part(
						parent,
						"Star Inlay",
						Vector3.new(0.23, 0.08, 0.23),
						star,
						Enum.Material.Neon,
						ASTRAL
					)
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
	local second = if id == "twilight_field"
		then DUSK
		elseif id == "astral_field" then ASTRAL
		else Build.white
	Build.ring(
		parent,
		"Basalt Curb",
		center + Vector3.yAxis * 0.17,
		radius + 0.35,
		8,
		2.75,
		0.59,
		Enum.Material.Basalt,
		Build.slate,
		PHASE
	)
	local rim = Build.folder(parent, "Field Rim")
	for index = 0, 7 do
		local angle = index * math.pi / 4 + PHASE
		local nextAngle = angle + math.pi / 4
		local from = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local to = Vector3.new(math.cos(nextAngle), 0, math.sin(nextAngle))
		local along = (to - from).Unit
		local outer = center + Vector3.yAxis * 0.48
		local edge = Build.stroke(
			rim,
			"Luminous Field Rim",
			outer + from * radius + along * 0.32,
			outer + to * radius - along * 0.32,
			1.45,
			0.23,
			Enum.Material.Neon,
			accent
		)
		edge:SetAttribute("BorderIndex", index + 1)
		CollectionService:AddTag(edge, "FxBorderLight")

		local inner = center + Vector3.yAxis * 0.12
		Build.stroke(
			rim,
			"Inner Field Rim",
			inner + from * (radius - 2.7) + along * 0.08,
			inner + to * (radius - 2.7) - along * 0.08,
			0.32,
			0.13,
			Enum.Material.Neon,
			second
		)
	end
	Build.ring(
		parent,
		"Compass Rose",
		center + Vector3.yAxis * 0.11,
		half * 0.26,
		8,
		0.45,
		0.1,
		Enum.Material.Metal,
		Build.ash,
		PHASE
	)
	Build.ring(
		parent,
		"Compass Heart",
		center + Vector3.yAxis * 0.11,
		3.8,
		4,
		0.34,
		0.12,
		Enum.Material.Neon,
		second
	)

	for index = 0, 7 do
		local angle = index * math.pi / 4
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local level = center + Vector3.yAxis * 0.11
		local tip = level + radial * half * (if index % 2 == 0 then 0.79 else 0.64)
		Build.stroke(
			parent,
			"Compass Meridian",
			level + radial * 4.25,
			tip,
			0.27,
			0.09,
			Enum.Material.Metal,
			Build.ash
		)
		Build.part(
			parent,
			"Compass Jewel",
			Vector3.new(0.65, 0.18, 1.5),
			CFrame.lookAt(tip, tip + radial),
			Enum.Material.Neon,
			second
		)
	end

	cornerPillars(parent, center, half, accent, id)
end

return FieldPaving
