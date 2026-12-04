--!strict
-- Run with lune from the repository root. The commissioned footprint export
-- and the current world fixture are the placement authority for the Blender bake.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local fixture = require("../../../tests/tools/WorldFixture")

local function vector(value: Vector3): { number }
	return { value.X, value.Y, value.Z }
end

local function rgb(value: Color3): { number }
	return { math.round(value.R * 255), math.round(value.G * 255), math.round(value.B * 255) }
end

fixture.useAuthoredHeights()
local modules = fixture.worldModules
local api = fixture.load(modules.MapPaths)
local ground = fixture.load(modules.CosmosGround)
local paths = {}
local function record(parent, floor, start, finish, width, bend, accent, district)
	table.insert(paths, {
		parent = parent:GetFullName(),
		id = district,
		floor = floor,
		start = vector(start),
		finish = vector(finish),
		bend = bend,
		width = width,
		accent = rgb(accent),
	})
end

local pave = api.pave
function api.pave(island, parent, from, to, width)
	local start = ground.at(island, from.X, 0, from.Y)
	local finish = ground.at(island, to.X, 0, to.Y)
	local id = if island.geometry.Name == "Pale Hollow" then "pale_hollow" else island.geometry.Name
	record(parent, math.round(start.Y / 220) + 1, start, finish, width, 0, island.accent, id)
	return pave(island, parent, from, to, width)
end

local curved = api.curved
function api.curved(parent, district, from, to, width, bend)
	record(
		parent,
		district.floor,
		from,
		to,
		width,
		bend,
		district.accent,
		parent:GetAttribute("MapRoute")
	)
	return curved(parent, district, from, to, width, bend)
end

local world = fixture.load(fixture.systems.WorldBuilder).buildGeometry()
local parts = {}
local groundPieces = {}
local groundNames: { [string]: boolean } = {
	["Terrace Retaining Wall"] = true,
	["Terrace Coping"] = true,
	["Board Retaining Foot"] = true,
	["Altar Court"] = true,
	["Portal Approach Step"] = true,
	["Portal Foundation"] = true,
	["Portal Landing"] = true,
	["Drift Basin"] = true,
	["Drift Basin Approach"] = true,
	["Collector Court"] = true,
	["Star Map Floor"] = true,
	["Galaxy Dais"] = true,
}
for _, part in world:GetDescendants() do
	if
		part:IsA("BasePart")
		and (
			part:GetAttribute("MapCourt")
			or part.Name == "Lift Approach"
			or part.Name == "Court Floor"
		)
	then
		table.insert(parts, {
			name = part:GetFullName(),
			frame = { part.CFrame:GetComponents() },
			size = vector(part.Size),
		})
	end
	if part:IsA("BasePart") and groundNames[part.Name] then
		local route, zone
		local ancestor = part.Parent
		while ancestor do
			route = route or ancestor:GetAttribute("MapRoute")
			if ancestor.Parent and ancestor.Parent.Name:match("^Floor%d$") then
				zone = ancestor.Name
			end
			ancestor = ancestor.Parent
		end
		table.insert(groundPieces, {
			name = part:GetFullName(),
			kind = part.Name,
			floor = math.round(part.Position.Y / 220) + 1,
			route = route,
			zone = zone,
			frame = { part.CFrame:GetComponents() },
			size = vector(part.Size),
		})
	end
end
local fields = {}
for _, field in world.Fields:GetChildren() do
	fields[field.Name] = {
		frame = { field.CFrame:GetComponents() },
		size = vector(field.Size),
	}
end
local layout = fixture.load(modules.Layout)
local basins = {}
for floor = 1, #layout.floors do
	local spec = layout.basin(floor)
	local bank = math.huge
	for index = 1, 24 do
		local angle = index * math.pi / 12
		local radial = roblox.Vector3.new(math.cos(angle), 0, math.sin(angle)) * spec.radius
		bank = math.min(bank, assert(layout.heightOnFloor(floor, spec.center + radial)))
	end
	local bed = assert(layout.heightOnFloor(floor, spec.center))
	local top = math.min(bank - 0.65, bed + 5.4) + 0.095
	basins[floor] = {
		center = { spec.center.X, top, spec.center.Z },
		radius = spec.radius,
		color = rgb(spec.color),
	}
end
fs.writeDir("build/paths12")
fs.writeFile(process.args[1] or "build/paths12/layout.json", serde.encode("json", {
	paths = paths,
	decks = parts,
	fields = fields,
	groundPieces = groundPieces,
	basins = basins,
}, true) .. "\n")
print(string.format("Exported %d path calls and %d decks", #paths, #parts))
