--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local ModelKit = require(script.Parent.ModelKit)
local Props = require(script.Parent.Props)

local RuneSanctum = {}
local RADIUS = 9
local altars: { [Types.RuneAltarId]: Types.RuneAltarDef } = {}
for _, definition in Config.RuneAltars do
	altars[definition.id] = definition
end

local function engraving(parent: Instance, face: CFrame, color: Color3, flipped: boolean)
	local side = if flipped then -1 else 1
	local points = {
		Vector2.new(-0.35, 0.45),
		Vector2.new(0, 0.88),
		Vector2.new(0.35, 0.45),
		Vector2.new(0, 0.08),
		Vector2.new(0, -0.72),
		Vector2.new(0.3 * side, -0.32),
	}
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		Build.stroke(
			parent,
			"Constellation Glyph",
			face * Vector3.new(a.X, a.Y, 0),
			face * Vector3.new(b.X, b.Y, 0),
			0.1,
			0.1,
			Enum.Material.Neon,
			color
		)
	end
end

local function pillar(parent: Instance, frame: CFrame, def: Types.RuneAltarDef, variant: number)
	local color = def.color
	local stone = Build.slate:Lerp(def.secondary, 0.34)
	Props.pier(parent, frame, 8, 1.85)
	Build.part(
		parent,
		"Recessed Glyph Channel",
		Vector3.new(1.19, 5.4, 0.15),
		frame * CFrame.new(0, 4.2, -0.94),
		Enum.Material.Basalt,
		Build.black
	)
	for index = 1, 2 do
		local face = frame
			* CFrame.new(0, 2.75 + index * 1.2, -1.05)
			* CFrame.Angles(0, 0, if index == 1 then 0 else math.pi)
		engraving(parent, face, color, (index + variant) % 2 == 0)
	end
	local top = frame.Position + Vector3.yAxis * 8.3
	Build.disc(parent, "Brazier Bowl", top, 1.88, 0.6, Enum.Material.Metal, stone)
	Build.disc(
		parent,
		"Brazier Embers",
		top + Vector3.yAxis * 0.32,
		1.34,
		0.12,
		Enum.Material.Neon,
		def.secondary:Lerp(color, 0.6)
	)
	for index = 1, 3 do
		local angle = index * 2 * math.pi / 3
		Props.shard(
			parent,
			top + Vector3.new(math.cos(angle) * 0.54, 0.34, math.sin(angle) * 0.54),
			0.8 + index * 0.29,
			0.36,
			CFrame.Angles(0.22, angle, 0.13),
			Enum.Material.Neon,
			color
		)
	end
end

local function crystalShard(
	parent: Instance,
	position: Vector3,
	height: number,
	width: number,
	rotation: CFrame,
	material: Enum.Material,
	color: Color3,
	centerpiece: boolean?
)
	local prism, facet = Props.shard(parent, position, height, width, rotation, material, color)
	prism:SetAttribute("KitEffect", if centerpiece then "Crystal" else "Facet")
	facet:SetAttribute("KitEffect", "Facet")
end

local function stonework(parent: Model, frame: CFrame, def: Types.RuneAltarDef)
	local center = frame.Position
	Build.disc(
		parent,
		"Runic Platform",
		center - Vector3.yAxis * 0.19,
		11.3,
		0.58,
		Enum.Material.Slate,
		Build.slate:Lerp(def.secondary, 0.25)
	)
	Build.disc(
		parent,
		"Reactive Inlay",
		center + Vector3.yAxis * 0.112,
		7.9,
		0.035,
		Enum.Material.Metal,
		Build.black
	)
	Build.ring(
		parent,
		"Resonance Ring",
		center + Vector3.yAxis * 0.18,
		8.65,
		24,
		0.54,
		0.13,
		Enum.Material.Neon,
		def.color
	)
	Build.ring(
		parent,
		"Calibration Ring",
		center + Vector3.yAxis * 0.16,
		7.45,
		12,
		0.23,
		0.09,
		Enum.Material.Neon,
		def.secondary:Lerp(def.color, 0.35),
		math.pi / 12
	)
	for index = 1, 8 do
		local angle = index * math.pi / 4
		local at = frame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.13, -10.2)
		Build.part(
			parent,
			"Runic Circuit",
			Vector3.new(0.24, 0.12, 1.15),
			at,
			Enum.Material.Neon,
			def.color
		)
	end

	local crystal = center + Vector3.yAxis * 6.3
	for _, side in { -1, 1 } do
		for _, depth in { -1, 1 } do
			local foot = frame * Vector3.new(side * 10.4, 0, depth * 7)
			local facing = CFrame.lookAt(foot, foot + frame.LookVector)
			pillar(parent, facing, def, side * depth)
		end
	end
	Build.disc(
		parent,
		"Suspension Pedestal",
		center + Vector3.yAxis * 0.37,
		2.8,
		0.55,
		Enum.Material.Basalt,
		Build.black
	)
	Build.disc(
		parent,
		"Magnetic Collar",
		center + Vector3.yAxis * 0.66,
		2.35,
		0.15,
		Enum.Material.Neon,
		def.secondary:Lerp(def.color, 0.42)
	)
	local pose = frame.Rotation * CFrame.Angles(0.06, math.pi / 4, 0.13)
	crystalShard(parent, crystal, 5.65, 3.1, pose, Enum.Material.Neon, def.color, true)
	crystalShard(
		parent,
		crystal + pose.UpVector * 0.06,
		3.4,
		2.96,
		pose * CFrame.Angles(math.pi, 0, 0),
		Enum.Material.Neon,
		def.color
	)
	for _, side in { -1, 1 } do
		crystalShard(
			parent,
			crystal + pose.RightVector * (side * 1.92) - Vector3.yAxis * 0.8,
			3.8,
			0.58,
			pose * CFrame.Angles(0, 0, side * 0.23),
			Enum.Material.Glass,
			def.secondary
		)
	end
end

function RuneSanctum.altar(
	ctx: Build.Context,
	island: Ground.Island,
	id: Types.RuneAltarId,
	position: Vector2,
	entrance: Vector2,
	infoSide: number
)
	local definition = altars[id]
	local base = Ground.at(island, position.X, 0, position.Y)
	local entry = Ground.at(island, entrance.X, 0, entrance.Y)
	local court = CFrame.lookAt(base, entry)
	local frame = court + Vector3.yAxis * 0.16
	local anchor = Build.anchor(ctx.runeAltars, id, Vector3.new(RADIUS * 2, 0.2, RADIUS * 2), frame)
	anchor:SetAttribute("Radius", RADIUS)
	anchor:SetAttribute("Floor", Build.zone(definition.zone).floor)

	local parent = Build.model(island.geometry, definition.name, Enum.ModelStreamingMode.Atomic)
	parent:SetAttribute("MapAltar", id)
	local stone = island.stone:Lerp(definition.secondary, 0.26)
	Build.disc(
		parent,
		"Altar Court",
		base - Vector3.yAxis * 0.12,
		15,
		0.52,
		Enum.Material.Slate,
		stone,
		true
	).CastShadow =
		false
	for _, side in { -1, 1 } do
		local rail = court * CFrame.new(side * 5.8, 0.06, -21.5)
		Build.part(
			parent,
			"Court Approach Inlay",
			Vector3.new(0.22, 0.07, 14),
			rail,
			Enum.Material.Neon,
			definition.color
		)
	end
	local kit = ModelKit.place("RuneAltar", frame)
	if kit then
		ModelKit.tint(kit, definition.color, definition.secondary)
		kit.Parent = parent
	else
		stonework(parent, frame, definition)
	end
	local mount =
		Build.anchor(parent, "Altar Light Socket", Vector3.one, frame * CFrame.new(0, 5.6, 0))
	Build.pointLight(mount, definition.color, 20, 1.32)
	local titleFrame = frame * CFrame.new(0, 12.8, 4)
	Build.sign(parent, "Altar Name", titleFrame, 15.5, 2.2, definition.name, definition.color)
	Build.info(
		ctx,
		"runes_" .. id,
		entry + court.RightVector * (14 * infoSide),
		entry + court.LookVector * 8,
		definition.color
	)
end

function RuneSanctum.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	RuneSanctum.altar(ctx, island, "starter", Vector2.new(-26, -8), Vector2.new(-26, 22), 1)
	RuneSanctum.altar(ctx, island, "advanced", Vector2.new(26, -8), Vector2.new(26, 22), -1)
	for _, side in { -1, 1 } do
		Props.lantern(
			island.geometry,
			Ground.at(island, side * 13, 0, 23),
			Color3.fromRGB(255, 212, 151),
			true
		)
	end
	Masonry.board(
		ctx,
		island.geometry,
		"RuneUpgrades",
		Ground.at(island, -40, 0, 49),
		Ground.at(island, -6, 0, 61),
		island.accent
	)
	Masonry.board(
		ctx,
		island.geometry,
		"RuneIndex",
		Ground.at(island, 40, 0, 49),
		Ground.at(island, 6, 0, 61),
		island.accent
	)
end

return RuneSanctum
