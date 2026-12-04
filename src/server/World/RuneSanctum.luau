--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Visuals = require(script.Parent.PropVisuals)
local Props = require(script.Parent.Props)

local RuneSanctum = {}
local RADIUS = 9
local altars: { [Types.RuneAltarId]: Types.RuneAltarDef } = {}
for _, definition in Config.RuneAltars do
	altars[definition.id] = definition
end

local function stonework(parent: Model, frame: CFrame, def: Types.RuneAltarDef)
	local group = "Rune Platform " .. def.id
	local proxy = Build.disc(
		parent,
		"Runic Platform Proxy",
		frame.Position + Vector3.yAxis * 0.38,
		11,
		0.76,
		Enum.Material.Slate,
		Build.slate
	)
	Visuals.failureFallback(proxy, group)
	Visuals.place(parent, "altar", frame, {
		name = "Runic Platform",
		color = Build.white:Lerp(def.secondary, 0.18),
		fallbackGroup = group,
		fallbackShape = "None",
	})
	Visuals.place(parent, "altar_inlay", frame, {
		name = "Resonance Dial",
		material = Enum.Material.Neon,
		color = def.color,
		fallbackShape = "None",
	})
	for _, side in { -1, 1 } do
		local foot = frame * CFrame.new(side * 7.75, 0, 4.5)
		Visuals.place(parent, "rune_pillar", foot, {
			name = "Rune Brazier",
			fallbackColor = Build.slate,
		})
		Visuals.place(parent, "rune_pillar_inlay", foot, {
			name = "Brazier Runes",
			material = Enum.Material.Neon,
			color = def.color,
			fallbackShape = "None",
		})
	end

	local crystal = frame * CFrame.new(0, 0, 5.95)
	local core = Visuals.place(parent, "rune_crystal_core", crystal, {
		name = "Suspended Rune Crystal",
		material = Enum.Material.Neon,
		color = def.color,
	})
	core:SetAttribute("KitEffect", "Crystal")
	local facets = Visuals.place(parent, "rune_crystal_facets", crystal, {
		name = "Suspended Rune Facets",
		material = Enum.Material.Glass,
		color = def.secondary:Lerp(def.color, 0.28),
		transparency = 0.12,
		fallbackShape = "None",
	})
	facets:SetAttribute("KitEffect", "Facet")
end

function RuneSanctum.altar(
	ctx: Build.Context,
	island: Ground.Island,
	id: Types.RuneAltarId,
	position: Vector2,
	entrance: Vector2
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
	local collider = Build.disc(
		parent,
		"Altar Court",
		base - Vector3.yAxis * 0.12,
		15,
		0.52,
		Enum.Material.Slate,
		stone,
		true
	)
	collider.CastShadow = false
	local courtGroup = "Altar Court " .. id
	Visuals.failureFallback(collider, courtGroup)
	Visuals.place(parent, "altar_court", CFrame.new(base), {
		name = "Carved Altar Court",
		color = Build.white:Lerp(definition.secondary, 0.18),
		fallbackGroup = courtGroup,
		fallbackShape = "None",
	})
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
	stonework(parent, frame, definition)
	local mount =
		Build.anchor(parent, "Altar Light Socket", Vector3.one, frame * CFrame.new(0, 5.6, 0))
	Build.pointLight(mount, definition.color, 20, 1.32)
	local titleFrame = frame * CFrame.new(0, 12.8, 4)
	Build.sign(parent, "Altar Name", titleFrame, 15.5, 2.2, definition.name, definition.color)
	Build.info(ctx, "runes_" .. id, definition.color)
end

function RuneSanctum.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	RuneSanctum.altar(ctx, island, "starter", Vector2.new(-26, -8), Vector2.new(-26, 22))
	RuneSanctum.altar(ctx, island, "advanced", Vector2.new(26, -8), Vector2.new(26, 22))
	for _, side in { -1, 1 } do
		Props.lantern(
			island.geometry,
			Ground.at(island, side * 13, 0, 23),
			Color3.fromRGB(255, 212, 151),
			true
		)
	end
	Build.placeBoard(ctx.boards, "RuneUpgrades", island.accent)
	Build.placeBoard(ctx.boards, "RuneIndex", island.accent)
end

return RuneSanctum
