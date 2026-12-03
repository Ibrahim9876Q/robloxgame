--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local Bridges = {}

local WIDTH = 22
local APPROACH_RADIUS = 80
local BRIDGE_RADIUS = 152
local LEVEL_NECK = 12
local DECK_Y = 0.12
local SEGMENT_OVERLAP = 2.8

local function gate(
	ctx: Build.Context,
	definition: Types.ZoneDef,
	position: Vector3,
	outgoing: Vector3
)
	local accent = definition.accent
	local model = Build.model(ctx.gates, definition.id, Enum.ModelStreamingMode.Atomic)
	model:SetAttribute("ZoneId", definition.id)
	local frame = CFrame.lookAt(position, position - outgoing)
	local barrier = Build.part(
		model,
		"Barrier",
		Vector3.new(WIDTH + 0.8, 18, 0.8),
		frame * CFrame.new(0, 8.6, 0),
		Enum.Material.Glass,
		accent,
		true
	)
	barrier.Transparency = 0.43
	barrier.CastShadow = false
	model.PrimaryPart = barrier

	local left = (frame * CFrame.new(-WIDTH / 2, 0, 0)).Position
	local right = (frame * CFrame.new(WIDTH / 2, 0, 0)).Position
	Masonry.edge(model, left, right, position.Y + 17.6, position.Y + 55)
	Masonry.edge(model, left, right, position.Y - 40, position.Y - 0.35)
	for _, side in { -1, 1 } do
		local edge = frame * CFrame.new(side * (WIDTH / 2 + 1.15), 0, 0)
		Build.part(
			model,
			"Gateway Tower",
			Vector3.new(2.9, 18.1, 4.2),
			edge * CFrame.new(0, 8.5, 0),
			Enum.Material.Basalt,
			Build.slate,
			true
		)
		Build.part(
			model,
			"Gateway Seam",
			Vector3.new(0.31, 15.6, 0.19),
			edge * CFrame.new(0, 8.7, -2.13),
			Enum.Material.Neon,
			accent
		)
		local wing = Build.part(
			model,
			"Gateway Wing",
			Vector3.new(7.7, 15.2, 0.66),
			frame * CFrame.new(side * (WIDTH / 2 + 4.55), 6.9, 0),
			Enum.Material.Glass,
			accent,
			true
		)
		wing.Transparency = 0.63
		wing.CastShadow = false
		Build.stroke(
			model,
			"Wing Trace",
			(frame * CFrame.new(side * (WIDTH / 2 + 1.5), 14.55, 0)).Position,
			(frame * CFrame.new(side * (WIDTH / 2 + 8.35), 14.55, 0)).Position,
			0.38,
			0.2,
			Enum.Material.Neon,
			accent
		)
	end
	Build.part(
		model,
		"Gateway Crown",
		Vector3.new(WIDTH + 5.6, 0.9, 4.4),
		frame * CFrame.new(0, 17.8, 0),
		Enum.Material.Metal,
		Build.slate,
		true
	)
	Build.sign(
		model,
		"Zone Name",
		frame * CFrame.new(0, 24.1, -1),
		25,
		3.4,
		definition.name,
		accent
	)
	-- GateController places the milestone SurfaceGui on this Front face.
	Build.part(
		model,
		"Sign",
		Vector3.new(13.8, 4.75, 0.46),
		frame * CFrame.new(0, 20.8, -0.96),
		Enum.Material.Slate,
		Build.black
	)
end

local function deck(
	parent: Model,
	from: Vector3,
	to: Vector3,
	accent: Color3,
	index: number,
	count: number
)
	local frame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	local length = (to - from).Magnitude
	local glass = Build.part(
		parent,
		"Deck",
		Vector3.new(WIDTH, 0.72, length + SEGMENT_OVERLAP),
		frame * CFrame.new(0, -0.36, 0),
		Enum.Material.Neon,
		accent:Lerp(Build.slate, 0.58),
		true
	)
	glass.Transparency = 0.32
	glass.CastShadow = false
	glass:SetAttribute("BridgeIndex", index)
	for _, side in { -1, 1 } do
		local edge = frame * CFrame.new(side * (WIDTH / 2 - 0.35), 0, 0)
		local guard = Build.part(
			parent,
			"Rail",
			Vector3.new(0.55, 3.5, length + SEGMENT_OVERLAP),
			edge * CFrame.new(0, 1.48, 0),
			Enum.Material.Glass,
			accent,
			true
		)
		guard.Transparency = 0.71
		guard.CastShadow = false
		Build.part(
			parent,
			"Rail Light",
			Vector3.new(0.34, 0.22, length + SEGMENT_OVERLAP),
			edge * CFrame.new(0, 3.2, 0),
			Enum.Material.Neon,
			accent
		)
	end
	local current = Build.part(
		parent,
		"Current Inlay",
		Vector3.new(1.6, 0.06, math.max(1, length - 1.1)),
		frame * CFrame.new(0, 0.035, 0),
		Enum.Material.Neon,
		accent
	)
	current.Transparency = 0.47
	current:SetAttribute("BridgeIndex", index)
	current:SetAttribute("FlowPhase", (index - 1) / count)
end

local function grade(t: number): number
	-- Level joins, eased into a constant grade across the long middle span.
	local ease = 0.17
	local scale = 1 / (1 - ease)
	if t < ease then
		return scale * t ^ 2 / (2 * ease)
	elseif t > 1 - ease then
		return 1 - scale * (1 - t) ^ 2 / (2 * ease)
	end
	return scale * (t - ease / 2)
end

function Bridges.build(
	ctx: Build.Context,
	parent: Folder,
	island: Ground.Island,
	definition: Types.ZoneDef
)
	local outgoing = island.frame.LookVector
	local side = island.frame.RightVector
	local start = outgoing * BRIDGE_RADIUS + Vector3.yAxis * DECK_Y
	local neckEnd = start + outgoing * LEVEL_NECK
	local finish = Ground.at(island, 0, 0.055, island.radius - 8)
	local approach = Build.folder(parent, definition.id .. " Approach")
	Masonry.path(approach, outgoing * APPROACH_RADIUS + Vector3.yAxis * DECK_Y, start, WIDTH)
	for _, sign in { -1, 1 } do
		local offset = side * sign * (WIDTH / 2 - 0.6)
		Build.stroke(
			approach,
			"Approach Light",
			outgoing * (APPROACH_RADIUS + 9) + offset + Vector3.yAxis * 0.17,
			start + offset + Vector3.yAxis * 0.05,
			0.26,
			0.08,
			Enum.Material.Neon,
			definition.accent
		)
		Props.lantern(approach, start + offset - outgoing * 6, definition.accent, false)
	end

	local model = Build.model(parent, definition.id, Enum.ModelStreamingMode.Atomic)
	local run = (finish - neckEnd):Dot(outgoing)
	local rise = finish.Y - neckEnd.Y
	local segments = math.ceil(run / 11)
	local count = segments + 1
	model:SetAttribute("ZoneId", definition.id)
	model:SetAttribute("Accent", definition.accent)
	model:SetAttribute("BridgeCount", count)

	deck(model, start, neckEnd, definition.accent, 1, count)
	local previous = neckEnd
	for index = 1, segments do
		local t = index / segments
		local bend = 8 * math.sin(math.pi * t) ^ 2
		local point = neckEnd
			+ outgoing * (t * run)
			+ side * bend
			+ Vector3.yAxis * (rise * grade(t))
		deck(model, previous, point, definition.accent, index + 1, count)
		previous = point
	end
	CollectionService:AddTag(model, "FxBridge")
	gate(ctx, definition, start + outgoing * 5, outgoing)
end

return Bridges
