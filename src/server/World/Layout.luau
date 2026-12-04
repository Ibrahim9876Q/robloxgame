--!strict

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local sites = require(script.Parent.LayoutSites)
local Landforms = require(script.Parent.LayoutLandforms)
local TerrainHeights = require(script.Parent.TerrainHeights)

export type Island = {
	id: string,
	floor: number,
	center: Vector3,
	radius: number,
	theme: string,
	accent: Color3,
	accent2: Color3,
}
export type District = {
	id: string,
	floor: number,
	center: Vector3,
	radius: number,
	theme: string,
	accent: Color3,
	accent2: Color3,
	frame: CFrame,
	stone: Color3,
	material: Enum.Material,
	spawn: Vector2,
	target: Vector2,
}
export type Floor = {
	center: Vector3,
	radius: number,
	color: Color3,
	stone: Color3,
	material: Enum.Material,
	name: string,
}
export type SlotKind = "tree" | "prop" | "lantern" | "cluster"
export type Slot = { cframe: CFrame, size: Vector3, kind: SlotKind, style: string? }
export type Board = {
	floor: number,
	foot: CFrame,
	frame: CFrame,
	width: number,
	height: number,
	relief: number,
}

local Layout = {}
type MeshHeight = (number, number, number) -> number?
local meshHeight: MeshHeight? = nil
Layout.decorHeightAt = nil :: ((Vector3) -> number?)?
local v3 = Vector3.new
local rgb = Color3.fromRGB
local AXIS = Vector3.yAxis

Layout.hubHalf = 100
Layout.sides = 24
Layout.liftSites = { Vector2.new(76, -76), Vector2.new(-76, 48) }
Layout.liftHalf = 7.5
Layout.liftInward = { Vector3.zAxis, Vector3.xAxis }
Layout.monument = v3(0, 0, 114)
Layout.floors = {
	{
		center = Vector3.zero,
		radius = 267,
		color = rgb(223, 187, 248),
		stone = rgb(92, 119, 85),
		material = Enum.Material.Slate,
		name = "Pale Hollow",
	},
	{
		center = v3(0, 220, 0),
		radius = 374,
		color = rgb(255, 192, 97),
		stone = rgb(159, 151, 115),
		material = Enum.Material.Limestone,
		name = "Ascension Terrace",
	},
	{
		center = v3(0, 440, 0),
		radius = 372,
		color = rgb(150, 166, 255),
		stone = rgb(111, 115, 161),
		material = Enum.Material.Slate,
		name = "Transcendence Crown",
	},
} :: { Floor }

local islands: { Island } = {}
local districts: { [string]: District } = {}
local byFloor: { { District } } = { {}, {}, {} }
for _, zone in Config.Zones do
	local site = sites[zone.id]
	local direction = v3(math.cos(math.rad(site.angle)), 0, math.sin(math.rad(site.angle)))
	local center = Layout.floors[zone.floor].center + direction * site.distance + AXIS * site.rise
	local island: Island = {
		id = zone.id,
		floor = zone.floor,
		center = center,
		radius = site.radius,
		theme = zone.id,
		accent = zone.accent,
		accent2 = site.second,
	}
	table.insert(islands, table.freeze(island))
	local district: District = {
		id = island.id,
		floor = island.floor,
		center = island.center,
		radius = island.radius,
		theme = island.theme,
		accent = island.accent,
		accent2 = island.accent2,
		frame = if site.distance == 0
			then CFrame.new(center)
			else CFrame.lookAt(center, center + direction),
		stone = site.stone,
		material = site.material,
		spawn = site.spawn,
		target = site.target,
	}
	districts[zone.id] = table.freeze(district)
	if site.distance > 0 then
		table.insert(byFloor[zone.floor], district)
	end
end

for floor = 2, 3 do
	local level = Layout.floors[floor]
	local id, theme = "hub_" .. floor, "hub" .. floor
	local hub: Island = {
		id = id,
		floor = floor,
		center = level.center,
		radius = 110,
		theme = theme,
		accent = level.color,
		accent2 = level.stone,
	}
	table.insert(islands, table.freeze(hub))
	districts[id] = table.freeze({
		id = id,
		floor = floor,
		center = level.center,
		radius = hub.radius,
		theme = theme,
		accent = level.color,
		accent2 = level.stone,
		frame = CFrame.new(level.center),
		stone = level.stone,
		material = level.material,
		spawn = Vector2.zero,
		target = Vector2.zero,
	})
end

table.freeze(islands)

function Layout.islands(): { Island }
	return islands
end

function Layout.district(id: string): District
	return assert(districts[id], id)
end

function Layout.hole(floor: number, position: Vector3, margin: number?): boolean
	for i, site in Layout.liftSites do
		local reach = Layout.liftHalf + (margin or 0)
		if
			(floor == i or floor == i + 1)
			and math.abs(position.X - site.X) < reach
			and math.abs(position.Z - site.Y) < reach
		then
			return true
		end
	end
	return false
end

-- The same vertices are used by the landscape builder and by placement.
local rings: { { { Vector3 } } } = {}
local terrainProfiles: { TerrainHeights.Profile } = {}
for floor, level in Layout.floors do
	local influences = {}
	for _, district in byFloor[floor] do
		table.insert(influences, {
			direction = district.frame.LookVector,
			rise = district.center.Y - level.center.Y,
		})
	end
	rings[floor] =
		Landforms.rings(floor, level.center, level.radius, Layout.hubHalf, Layout.sides, influences)
	terrainProfiles[floor] = TerrainHeights.new(floor, level.center.Y, Layout.hubHalf, rings[floor])
end

function Layout.rings(floor: number): { { Vector3 } }
	return rings[floor]
end

function Layout.basin(floor: number): Landforms.Basin
	return Landforms.basin(floor)
end

function Layout.terrainProfile(floor: number): TerrainHeights.Profile
	return terrainProfiles[floor]
end

function Layout.useMeshSurface(height: MeshHeight, decorHeight: (Vector3) -> number?)
	meshHeight = height
	Layout.decorHeightAt = decorHeight
end

function Layout.authoredHeightOnFloor(floor: number, position: Vector3): number?
	local profile = terrainProfiles[floor]
	if
		Layout.hole(floor, position)
		or TerrainHeights.inset(profile, position.X, position.Z) < 0
	then
		return nil
	end
	return TerrainHeights.sample(profile, position.X, position.Z)
end

function Layout.heightOnFloor(floor: number, position: Vector3): number?
	if meshHeight then
		return if Layout.hole(floor, position)
			then nil
			else meshHeight(floor, position.X, position.Z)
	end
	return Layout.authoredHeightOnFloor(floor, position)
end

function Layout.heightAt(position: Vector3): number?
	local floor = math.clamp(math.floor(position.Y / 220 + 0.5) + 1, 1, #Layout.floors)
	return Layout.heightOnFloor(floor, position)
end

local boards: { [string]: Board } = {}
local frames: { [string]: CFrame } = {}

local function slot(
	name: string,
	floor: number,
	base: Vector3,
	aim: Vector3,
	width: number,
	height: number,
	info: boolean?
)
	local y = assert(Layout.heightOnFloor(floor, base), name)
	local foot = v3(base.X, y, base.Z)
	local facing = CFrame.lookAt(foot, foot + v3(aim.X, 0, aim.Z))
	local low, high = y, y
	for _, x in { -width / 2 - 1.5, 0, width / 2 + 1.5 } do
		for _, z in { -1.9, 0, 1.9 } do
			local ground = assert(Layout.heightOnFloor(floor, facing * v3(x, 0, z)), name)
			low, high = math.min(low, ground), math.max(high, ground)
		end
	end
	facing += AXIS * (high - y)
	local frame = facing + AXIS * (height / 2 + (if info then 0.9 else 0.96))
	boards[name] = table.freeze({
		floor = floor,
		foot = facing,
		frame = frame,
		width = width,
		height = height,
		relief = high - low,
	})
	frames[name] = frame
end

local function localBoard(
	name: string,
	id: string,
	x: number,
	z: number,
	dx: number,
	dz: number,
	width: number?,
	height: number?
)
	local district = districts[id]
	slot(
		name,
		district.floor,
		district.frame * v3(x, 0, z),
		district.frame:VectorToWorldSpace(v3(dx, 0, dz)),
		width or 16,
		height or 10,
		width == nil
	)
end

slot("EssenceUpgrades", 1, v3(-72, 0, 15), Vector3.xAxis, 24, 13)
slot("upgrades", 1, v3(-72, 0, 44), Vector3.xAxis, 16, 10, true)
slot("Ascend", 1, v3(72, 0, 15), -Vector3.xAxis, 24, 13)
slot("ascension", 1, v3(72, 0, 44), -Vector3.xAxis, 16, 10, true)
slot("AscensionUpgrades", 1, v3(72, 0, -26), -Vector3.xAxis, 24, 13)
slot("Classes", 1, v3(-54, 0, 87), -Vector3.zAxis, 24, 13)
slot("classes", 1, v3(-83, 0, 87), -Vector3.zAxis, 16, 10, true)
slot("Achievements", 1, v3(59, 0, 89), -Vector3.zAxis, 35, 13)
slot("essence", 1, v3(-27, 0, -61), Vector3.zAxis, 16, 10, true)
slot("teleport", 1, v3(56, 0, -80), Vector3.zAxis, 16, 10, true)
for floor, level in Layout.floors do
	slot(
		"floor" .. floor,
		floor,
		level.center + (if floor == 1 then v3(21, 0, -72) else v3(21, 0, 29)),
		if floor == 1 then Vector3.zAxis else -Vector3.zAxis,
		23,
		14
	)
end

localBoard("RuneUpgrades", "rune_sanctum", -41, 47, 0, 1, 24, 13)
localBoard("RuneIndex", "rune_sanctum", 41, 47, 0, 1, 24, 13)
localBoard("runes_starter", "rune_sanctum", -43, 11, 0, 1)
localBoard("runes_advanced", "rune_sanctum", 43, 11, 0, 1)
localBoard("Titles", "aura_shrine", -38, -2, 0, 1, 24, 13)
localBoard("titles", "aura_shrine", -69, -2, 0, 1)
localBoard("Rarities", "aura_shrine", 37, -34, 0, 1, 33, 15)
localBoard("EnergyUpgrades", "storm_spire", -30, 2, 1, 0, 24, 13)
localBoard("storm_spire", "storm_spire", -30, 31, 1, 0)
localBoard("twilight_field", "twilight_field", -30, 48, 0, 1)
localBoard("astral_field", "astral_field", -40, 33, 0, 1)
localBoard("runes_ancient", "astral_field", 55, 47, 0, 1)
localBoard("Galaxy", "starfall_isle", -72, 4, 1, 0, 24, 13)
localBoard("galaxy", "starfall_isle", -72, 33, 1, 0)
localBoard("stars", "starfall_isle", -30, -13, 0, 1)
localBoard("runes_prime", "starfall_isle", -84, 67, 1, 0)
localBoard("moon", "lunar_crater", -38, 40, 1, 1)
localBoard("comets", "comet_reach", -49, 51, 1, 1)
localBoard("Transcend", "rift", -30, -7, 1, 0, 24, 13)
localBoard("transcend", "rift", -30, 22, 1, 0)
localBoard("TranscendUpgrades", "rift", 29, -5, -1, 0, 24, 13)
localBoard("solar", "solar_array", -36, 27, 1, 1)
localBoard("nebula", "nebula_drift", -38, 41, 1, 1)
localBoard("VoidFeed", "void_singularity", -68, 21, 0, 1, 24, 13)
localBoard("void", "void_singularity", -39, 21, 0, 1)
localBoard("constellation", "constellation_peak", -33, 31, 1, 1)
localBoard("runes_celestial", "constellation_peak", -83, 67, 1, 0)
slot("Gate/pale_hollow", 1, v3(-66, 0, -61), Vector3.zAxis, 24, 10)
for _, row in byFloor do
	for _, district in row do
		local z = if district.id == "rune_sanctum" then 64 elseif district.floor == 1 then 55 else 84
		localBoard("Gate/" .. district.id, district.id, 24, z, 0, 1, 24, 10)
	end
end

table.freeze(boards)
table.freeze(frames)

function Layout.boardSlots(): { [string]: CFrame }
	return frames
end

function Layout.boardSites(): { [string]: Board }
	return boards
end

local decor: { [string]: { Slot } } = {}
function Layout.setDecorSlots(id: string, slots: { Slot })
	decor[id] = table.freeze(slots)
end

function Layout.decorSlots(islandId: string): { Slot }
	return decor[islandId] or {}
end

return Layout
