--!strict

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Mountain = require(script.Parent.FloorTwoLayout)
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
		center = v3(0, Mountain.base, 0),
		radius = 406,
		color = rgb(255, 192, 97),
		stone = rgb(159, 151, 115),
		material = Enum.Material.Limestone,
		name = "Ascension Mountain",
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
local mountainSites: { [string]: Mountain.Terrace } = {}
for _, terrace in Mountain.terraces do
	mountainSites[terrace.id] = terrace
end
for _, zone in Config.Zones do
	local site = sites[zone.id]
	local terrace = mountainSites[zone.id]
	local angle = math.rad(if terrace then terrace.angle else assert(site.angle, zone.id))
	local distance = if terrace then terrace.distance else assert(site.distance, zone.id)
	local rise = if terrace then terrace.rise else assert(site.rise, zone.id)
	local direction = v3(math.cos(angle), 0, math.sin(angle))
	local center = Layout.floors[zone.floor].center + direction * distance + AXIS * rise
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
		frame = if distance == 0
			then CFrame.new(center)
			else CFrame.lookAt(center, center + direction),
		stone = site.stone,
		material = site.material,
		spawn = site.spawn,
		target = site.target,
	}
	districts[zone.id] = table.freeze(district)
	if distance > 0 then
		table.insert(byFloor[zone.floor], district)
	end
end

do
	local floor = 3
	local level = Layout.floors[floor]
	local id, theme = "hub_3", "hub3"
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
local boardViews: { [string]: { activity: Vector3, approach: Vector3 } } = {}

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
	-- The retaining footing spans between height samples. Give the rotated
	-- footprint room above the Blender ground between those samples.
	local clearance = if boardViews[name] and high - low > 0.38 then 0.42 else 0
	facing += AXIS * (high - y + clearance)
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

local function activityBoard(
	name: string,
	floor: number,
	base: Vector3,
	activity: Vector3,
	approach: Vector3,
	width: number?,
	height: number?
)
	local direction = Vector3.new(activity.X - base.X, 0, activity.Z - base.Z).Unit
	local arrival = Vector3.new(approach.X - base.X, 0, approach.Z - base.Z).Unit
	-- Keep the face readable from the entry, even when the activity is farther
	-- into the district than the board.
	boardViews[name] = table.freeze({ activity = activity, approach = approach })
	slot(name, floor, base, direction + arrival * 0.65, width or 16, height or 10, width == nil)
end

local function districtBoard(
	name: string,
	id: string,
	offset: Vector2,
	target: Vector2?,
	width: number?,
	height: number?
)
	local district = districts[id]
	local frame = district.frame
	local activity = target or district.target
	activityBoard(
		name,
		district.floor,
		frame * v3(offset.X, 0, offset.Y),
		frame * v3(activity.X, 0, activity.Y),
		frame * v3(district.spawn.X, 0, district.spawn.Y),
		width,
		height
	)
end

local function fieldBoard(name: string, x: number, z: number, width: number?, height: number?)
	activityBoard(name, 1, v3(x, 0, z), Vector3.zero, v3(0, 0, 81), width, height)
end

fieldBoard("EssenceUpgrades", -72, 15, 24, 13)
fieldBoard("Rebirth", -72, -24, 24, 13)
fieldBoard("upgrades", -72, 44)
fieldBoard("Ascend", 72, 15, 24, 13)
fieldBoard("ascension", 72, 44)
fieldBoard("AscensionUpgrades", 72, -26, 24, 13)
slot("Classes", 1, v3(-54, 0, 87), -Vector3.zAxis, 24, 13)
slot("classes", 1, v3(-83, 0, 87), -Vector3.zAxis, 16, 10, true)
slot("Achievements", 1, v3(59, 0, 89), -Vector3.zAxis, 35, 13)
fieldBoard("essence", -27, -61)
slot("teleport", 1, v3(56, 0, -80), Vector3.zAxis, 16, 10, true)
for floor, level in Layout.floors do
	slot(
		"floor" .. floor,
		floor,
		level.center
			+ (
				if floor == 1
					then v3(21, 0, -72)
					elseif floor == 2 then v3(39, 0, 56)
					else v3(21, 0, 29)
			),
		if floor == 1 then Vector3.zAxis else -Vector3.zAxis,
		23,
		14
	)
end

local v2 = Vector2.new
districtBoard("RuneUpgrades", "rune_sanctum", v2(-41, 47), v2(-26, -8), 24, 13)
districtBoard("RuneIndex", "rune_sanctum", v2(41, 47), v2(26, -8), 24, 13)
districtBoard("runes_starter", "rune_sanctum", v2(-46, 11), v2(-26, -8))
districtBoard("runes_advanced", "rune_sanctum", v2(46, 11), v2(26, -8))
districtBoard("Titles", "aura_shrine", v2(-38, -2), nil, 24, 13)
districtBoard("titles", "aura_shrine", v2(-65, 18), nil)
districtBoard("Rarities", "aura_shrine", v2(37, -34), nil, 33, 15)
districtBoard("EnergyUpgrades", "storm_spire", v2(-30, 2), nil, 24, 13)
districtBoard("storm_spire", "storm_spire", v2(-30, 31))
districtBoard("twilight_field", "twilight_field", v2(63, -28))
districtBoard("TwilightEssenceUpgrades", "twilight_field", v2(65, 15), nil, 24, 13)
districtBoard("astral_field", "astral_field", v2(-40, 33), v2(0, -21))
districtBoard("runes_ancient", "astral_field", v2(55, 47), v2(26, 39))
districtBoard("Galaxy", "starfall_isle", v2(-72, 4), nil, 24, 13)
districtBoard("galaxy", "starfall_isle", v2(-72, 33))
districtBoard("stars", "starfall_isle", v2(-73, -29), v2(-46, -42))
districtBoard("runes_prime", "twilight_field", v2(-63, -72), Mountain.prime)
districtBoard("moon", "lunar_crater", v2(-56, 45), v2(-43, 22))
districtBoard("comets", "comet_reach", v2(-49, 51), v2(-39, 31))
districtBoard("Transcend", "rift", v2(-30, -7), nil, 24, 13)
districtBoard("transcend", "rift", v2(-30, 22))
districtBoard("TranscendUpgrades", "rift", v2(29, -5), nil, 24, 13)
districtBoard("solar", "solar_array", v2(-67, 35))
districtBoard("nebula", "nebula_drift", v2(-67, 45))
districtBoard("VoidFeed", "void_singularity", v2(-68, 21), nil, 24, 13)
districtBoard("void", "void_singularity", v2(-64, 56))
districtBoard("constellation", "constellation_peak", v2(-63, 29))
districtBoard("runes_celestial", "constellation_peak", v2(-83, 67), v2(-58, 68))
slot("Gate/pale_hollow", 1, v3(-66, 0, -61), Vector3.zAxis, 24, 10)
for _, row in byFloor do
	for _, district in row do
		local z = if district.id == "rune_sanctum"
			then 64
			elseif district.floor == 1 then 55
			elseif district.floor == Mountain.floor then 65
			else 84
		slot(
			"Gate/" .. district.id,
			district.floor,
			district.frame * v3(if district.floor == Mountain.floor then -26 else 24, 0, z),
			district.frame.ZVector,
			24,
			10
		)
	end
end

table.freeze(boards)
table.freeze(frames)
table.freeze(boardViews)

function Layout.boardSlots(): { [string]: CFrame }
	return frames
end

function Layout.boardSites(): { [string]: Board }
	return boards
end

function Layout.boardViews(): { [string]: { activity: Vector3, approach: Vector3 } }
	return boardViews
end

local decor: { [string]: { Slot } } = {}
function Layout.setDecorSlots(id: string, slots: { Slot })
	decor[id] = table.freeze(slots)
end

function Layout.decorSlots(islandId: string): { Slot }
	return decor[islandId] or {}
end

return Layout
