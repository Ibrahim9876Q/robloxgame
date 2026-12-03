--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local Routes = {}
local ROAD_WIDTH = 32
local CAUSEWAY_WIDTH = 24
local WALL_LOW = -95
local WALL_HIGH = 120
local BARRIER_HEIGHT = 16

local function v(x: number, z: number): Vector3
	return Vector3.new(x, 0, z)
end

local function border(parent: Instance, from: Vector3, to: Vector3)
	Masonry.edge(parent, from, to, WALL_LOW, WALL_HIGH)
end

local function opening(parent: Instance, from: Vector3, to: Vector3, center: Vector3, width: number)
	local side = (to - from).Unit * (width / 2)
	border(parent, from, center - side)
	border(parent, center + side, to)
end

-- Each zone is surrounded by a continuous collision boundary with openings only at its routes.
local function enclosure(
	parent: Instance,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	exits: { [string]: Vector3 },
	width: number
)
	local corners = { v(minX, minZ), v(maxX, minZ), v(maxX, maxZ), v(minX, maxZ) }
	local sides = { "north", "east", "south", "west" }
	for index, side in sides do
		local from = corners[index]
		local to = corners[index % 4 + 1]
		local exit = exits[side]
		if exit then
			opening(parent, from, to, exit, width)
		else
			border(parent, from, to)
		end
	end
end

local function gate(
	ctx: Build.Context,
	id: Types.ZoneId,
	position: Vector3,
	from: Vector3,
	width: number
)
	local definition = Build.zone(id)
	local accent = definition.accent
	local model = Build.model(ctx.gates, id, Enum.ModelStreamingMode.Atomic)
	model:SetAttribute("ZoneId", id)
	local frame = CFrame.lookAt(position, Vector3.new(from.X, position.Y, from.Z))
	local barrier = Build.part(
		model,
		"Barrier",
		Vector3.new(width + 0.7, BARRIER_HEIGHT, 0.7),
		frame * CFrame.new(0, BARRIER_HEIGHT / 2 - 0.65, 0),
		Enum.Material.Glass,
		accent,
		true
	)
	barrier.Transparency = 0.46
	barrier.CanQuery = true
	barrier.CastShadow = false
	model.PrimaryPart = barrier
	local gateLeft = frame:PointToWorldSpace(Vector3.new(-width / 2, 0, 0))
	local gateRight = frame:PointToWorldSpace(Vector3.new(width / 2, 0, 0))
	Masonry.edge(model, gateLeft, gateRight, position.Y + 15.35, WALL_HIGH)
	Masonry.edge(model, gateLeft, gateRight, WALL_LOW, position.Y - 0.65)

	Masonry.deck(
		model,
		"Threshold",
		position + Vector3.new(0, 0.08, 0),
		if math.abs(frame.LookVector.Z) > 0.5 then width + 3 else 4.5,
		if math.abs(frame.LookVector.Z) > 0.5 then 4.5 else width + 3,
		0.35,
		Enum.Material.Basalt,
		Build.black
	)
	for _, side in { -1, 1 } do
		local column = frame * CFrame.new(side * (width / 2 + 0.25), 0, 0)
		Props.pier(model, column, 15.4, 2.2)
		Build.part(
			model,
			"Gate Trace",
			Vector3.new(0.21, 14, 0.14),
			column * CFrame.new(0, 8, -1.14),
			Enum.Material.Neon,
			accent
		)
		Props.lantern(model, column.Position + frame.LookVector * 2.5, accent, true)
	end
	Build.part(
		model,
		"Gate Lintel",
		Vector3.new(width + 3.5, 1.3, 2.7),
		frame * CFrame.new(0, 15.9, 0),
		Enum.Material.Basalt,
		Build.slate
	)
	Build.part(
		model,
		"Upper Lintel",
		Vector3.new(width + 0.6, 0.55, 2.1),
		frame * CFrame.new(0, 16.8, 0.1),
		Enum.Material.Slate,
		Build.ash
	)
	Build.part(
		model,
		"Gate Frieze",
		Vector3.new(width + 2.2, 0.13, 0.16),
		frame * CFrame.new(0, 15.75, -1.39),
		Enum.Material.Neon,
		accent
	)

	-- The milestone display mounts on Sign. The permanent zone name has its own panel.
	for _, x in { -6.7, 6.7 } do
		Build.part(
			model,
			"Plaque Stile",
			Vector3.new(0.56, 7.2, 0.74),
			frame * CFrame.new(x, 19.8, 0),
			Enum.Material.Basalt,
			Build.slate
		)
	end
	Build.part(
		model,
		"Sign",
		Vector3.new(13, 5.1, 0.42),
		frame * CFrame.new(0, 19.05, -0.62),
		Enum.Material.Slate,
		Build.black
	)
	Build.sign(
		model,
		"Zone Name",
		frame * CFrame.new(0, 23.35, -0.46),
		20,
		3.3,
		definition.name,
		accent
	)
end

local function promenade(
	parent: Instance,
	from: Vector3,
	to: Vector3,
	accent: Color3,
	fenced: boolean,
	width: number
)
	Masonry.path(parent, from, to, width)
	local direction = (to - from).Unit
	local side = Vector3.new(-direction.Z, 0, direction.X).Unit
	local sections = math.max(1, math.floor((to - from).Magnitude / 24))
	for _, sign in { -1, 1 } do
		local offset = side * sign * (width / 2 - 1)
		if fenced then
			Props.fence(parent, from + offset, to + offset)
		end
		for index = 0, sections do
			local base = from:Lerp(to, index / sections) + offset
			Props.lantern(parent, base, accent, index % 2 == (if sign == 1 then 0 else 1))
		end
	end
end

function Routes.build(ctx: Build.Context)
	local parent = Build.folder(ctx.geometry, "Processional Ways")
	promenade(
		parent,
		Vector3.new(0, 0.08, -46),
		Vector3.new(0, 0.08, -168),
		Build.white,
		false,
		ROAD_WIDTH
	)
	promenade(
		parent,
		Vector3.new(-46, 0.08, 0),
		Vector3.new(-177, 0.08, 0),
		Build.white,
		false,
		ROAD_WIDTH
	)
	promenade(
		parent,
		Vector3.new(46, 0.08, 0),
		Vector3.new(98, 0.08, 0),
		Build.white,
		false,
		ROAD_WIDTH
	)
	promenade(
		parent,
		Vector3.new(98, 0.08, 0),
		Vector3.new(175, 24.08, 0),
		Build.zone("storm_spire").accent,
		true,
		ROAD_WIDTH
	)
	Masonry.path(parent, Vector3.new(175, 24.08, 0), Vector3.new(193, 24.08, 0), ROAD_WIDTH)
	promenade(
		parent,
		Vector3.new(0, 0.08, 46),
		Vector3.new(0, 0.08, 176),
		Build.white,
		false,
		ROAD_WIDTH
	)
	promenade(
		parent,
		Vector3.new(0, 0.08, -241),
		Vector3.new(0, 0.08, -328),
		Build.zone("rift").accent,
		true,
		CAUSEWAY_WIDTH
	)
	Masonry.deck(
		parent,
		"Hanging Causeway",
		Vector3.new(0, 0, -286),
		23.8,
		83,
		1.9,
		Enum.Material.Basalt,
		Build.black
	)
	for z = -258, -310, -13 do
		for _, x in { -9.3, 9.3 } do
			Build.part(
				parent,
				"Causeway Rib",
				Vector3.new(2.5, 9, 2.9),
				CFrame.new(x, -4.1, z) * CFrame.Angles(0, 0, x * 0.025),
				Enum.Material.Basalt,
				Build.slate
			)
		end
	end

	-- The Sanctum has a wide entrance from the hub and a narrower outlet to the Rift.
	border(parent, v(-66, -260), v(-66, -150))
	border(parent, v(66, -150), v(66, -260))
	opening(parent, v(-66, -150), v(66, -150), v(0, -150), ROAD_WIDTH)
	opening(parent, v(-66, -260), v(66, -260), v(0, -260), CAUSEWAY_WIDTH)
	enclosure(parent, -268, -154, -66, 66, { east = v(-154, 0) }, ROAD_WIDTH)
	enclosure(parent, 176, 270, -62, 62, { west = v(176, 0) }, ROAD_WIDTH)
	enclosure(parent, -64, 64, 158, 276, { north = v(0, 158) }, ROAD_WIDTH)
	enclosure(
		parent,
		-53,
		53,
		-412,
		-316,
		{ east = v(53, -360), south = v(0, -316) },
		CAUSEWAY_WIDTH
	)

	for _, side in { -1, 1 } do
		local edge = 12 * side
		border(parent, v(edge, -260), v(edge, -316))
		border(parent, v(53, -360 + edge), v(68, -360 + edge))
	end

	gate(ctx, "rune_sanctum", Vector3.new(0, 0.08, -150), v(0, -46), ROAD_WIDTH)
	gate(ctx, "aura_shrine", Vector3.new(-154, 0.08, 0), v(-46, 0), ROAD_WIDTH)
	gate(ctx, "storm_spire", Vector3.new(176, 24.08, 0), v(98, 0), ROAD_WIDTH)
	gate(ctx, "twilight_field", Vector3.new(0, 0.08, 158), v(0, 46), ROAD_WIDTH)
	gate(ctx, "rift", Vector3.new(0, 0.08, -274), v(0, -241), CAUSEWAY_WIDTH)
	gate(ctx, "astral_field", Vector3.new(63, 0.1, -360), v(35, -360), CAUSEWAY_WIDTH)
end

return Routes
