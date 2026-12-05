--!strict
-- Run from the repository root with lune run tests/tools/export-map.luau.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local fixture = require("./WorldFixture")

fixture.useAuthoredHeights()
local world = fixture.load(fixture.systems.WorldBuilder).buildGeometry()
local modules = fixture.worldModules
local layout = fixture.load(modules.Layout)
local mountain = fixture.load(modules.FloorTwoLayout)
local paving = fixture.load(modules.TerrainPaving)
local bounds = fixture.load(modules.MapBounds)
fixture.load(modules.CosmosScenery).slots(world)
fixture.load(modules.Build).decorate(world)

local STEP = 2
local TARGET = "build/map-export"
local function vector(point: Vector3): { number }
	return { point.X, point.Y, point.Z }
end

local function rgb(color: Color3): { number }
	return { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255) }
end

local function footprint(floor: number, part, box, kind: string)
	local plane = box.frame * roblox.CFrame.new(0, box.size.Y / 2, 0)
	local slopeX, slopeZ =
		-plane.UpVector.X / plane.UpVector.Y, -plane.UpVector.Z / plane.UpVector.Y
	local polygon = {}
	local function corner(x: number, z: number)
		local p = plane * roblox.Vector3.new(x, 0, z)
		table.insert(polygon, { p.X, p.Z })
	end
	if box.radius then
		for index = 0, 31 do
			local angle = math.pi * 2 * index / 32
			corner(box.radius * math.cos(angle), box.radius * math.sin(angle))
		end
	else
		local x, z = box.size.X / 2, box.size.Z / 2
		corner(-x, -z)
		corner(x, -z)
		corner(x, z)
		corner(-x, z)
	end
	return {
		name = part:GetFullName(),
		kind = kind,
		polygon = polygon,
		topY = plane.Y,
		topPlane = { slopeX, slopeZ, plane.Y - slopeX * plane.X - slopeZ * plane.Z },
		floor = floor,
		mountainSegment = part:GetAttribute("MountainSegment"),
	}
end

local footprints = { {}, {}, {} }
for _, surface in paving.collect(world) do
	local part = surface.part
	if part:FindFirstAncestor("Decor") then
		continue
	end
	local kind = if surface.footing
		then "footing"
		elseif part:GetAttribute("MapWalkway") then "path"
		elseif part:GetAttribute("MapCourt") then "plaza"
		else "base"
	table.insert(footprints[surface.floor], footprint(surface.floor, part, surface.box, kind))
end
for _, part in world.Fields:GetChildren() do
	local floor = math.clamp(math.round(part.Position.Y / 220) + 1, 1, #layout.floors)
	table.insert(footprints[floor], footprint(floor, part, bounds.part(part), "field"))
end

local function encode(value): string
	return serde.encode("json", value)
end

local function writeFloor(floor: number, level)
	local districts = {}
	for _, island in layout.islands() do
		if island.floor == floor then
			table.insert(districts, {
				id = island.id,
				center = vector(island.center),
				radius = island.radius,
				accent = rgb(island.accent),
				accent2 = rgb(island.accent2),
				stone = rgb(layout.district(island.id).stone),
			})
		end
	end
	local holes = {}
	for index, site in layout.liftSites do
		if floor == index or floor == index + 1 then
			local half = layout.liftHalf
			table.insert(
				holes,
				{ min = { site.X - half, site.Y - half }, max = { site.X + half, site.Y + half } }
			)
		end
	end
	local routeSegments = nil
	if floor == mountain.floor then
		routeSegments = {}
		for index, terrace in mountain.terraces do
			local points = {}
			for sample = 0, 48 do
				table.insert(points, vector(mountain.point(index, sample / 48)))
			end
			table.insert(routeSegments, {
				index = index,
				destination = terrace.id,
				title = terrace.title,
				width = mountain.width,
				points = points,
			})
		end
	end
	local header = encode({
		schemaVersion = 1,
		floor = floor,
		name = level.name,
		center = vector(level.center),
		radius = level.radius,
		districts = districts,
		footprints = footprints[floor],
		holes = holes,
		routeSegments = routeSegments,
	})
	local limit = math.ceil((level.radius + 42) / STEP) * STEP
	local size = 2 * limit / STEP + 1
	local heights, ids = {}, {}
	local samples = 0
	for z = -limit, limit, STEP do
		local heightRow, idRow = {}, {}
		for x = -limit, limit, STEP do
			local y = layout.heightOnFloor(floor, roblox.Vector3.new(x, level.center.Y, z))
			local district, closest = 0, math.huge
			if y then
				samples += 1
				for index, info in districts do
					local dx, dz = x - info.center[1], z - info.center[3]
					local distance = math.sqrt(dx * dx + dz * dz) - info.radius * 0.47
					if distance < closest then
						district, closest = index, distance
					end
				end
			end
			table.insert(heightRow, if y then string.format("%.2f", y) else "null")
			table.insert(idRow, tostring(district))
		end
		table.insert(heights, "[" .. table.concat(heightRow, ",") .. "]")
		table.insert(ids, "[" .. table.concat(idRow, ",") .. "]")
	end
	local grid = string.format(
		'"grid":{"origin":[%d,%d],"step":%d,"size":[%d,%d],"heights":[',
		-limit,
		-limit,
		STEP,
		size,
		size
	)
	local path = string.format("%s/floor%d.json", TARGET, floor)
	fs.writeFile(
		path,
		header:sub(1, -2)
			.. ","
			.. grid
			.. table.concat(heights, ",\n")
			.. '],"districtIds":['
			.. table.concat(ids, ",\n")
			.. "]}}\n"
	)
	print(string.format("%s %d valid heights, %d footprints", path, samples, #footprints[floor]))
end

if not fs.isDir(TARGET) then
	fs.writeDir(TARGET)
end
for floor, level in layout.floors do
	if not process.args[1] or tonumber(process.args[1]) == floor then
		writeFloor(floor, level)
	end
end
