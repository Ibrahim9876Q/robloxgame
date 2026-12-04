--!strict

local Workspace = game:GetService("Workspace")
local Bounds = require(script.Parent.MapBounds)
local Layout = require(script.Parent.Layout)
local Heights = require(script.Parent.TerrainHeights)

local Paving = {}
Paving.clearance = 0.15
local GRADE_CLEARANCE = Heights.cell / 2 + 0.52
local FULL_MARGIN = Heights.cell * math.sqrt(2)
local SHOULDER = Heights.cell
local SAMPLE_STEP = Heights.cell / 2
local MAX_GAP = 0.24

type Surface = { part: BasePart, box: Bounds.Box, floor: number, cap: boolean, footing: boolean }
export type Surfaces = { Surface }
export type Probe = (Vector3) -> number?
export type Update = (number, number, number) -> ()
local graded = {
	["Field Foundation"] = true,
	["Starfall Paving"] = true,
	["Drift Basin"] = true,
	["Drift Basin Approach"] = true,
	["Court Floor"] = true,
	["Altar Court"] = true,
	["Altar Surface"] = true,
	["Collector Court"] = true,
	["Conduit Foundation"] = true,
	["Galaxy Dais"] = true,
	["Board Terrace"] = true,
	["Board Terrace Approach"] = true,
	["Paved Way"] = true,
	["Portal Foundation"] = true,
	["Portal Approach Step"] = true,
	["Monument Plaza"] = true,
}

local function surfaceOnFloor(
	part: BasePart,
	box: Bounds.Box,
	cap: boolean,
	footing: boolean
): Surface
	local altitude = box.frame.Position.Y
	local floor = math.clamp(math.round(altitude / 220) + 1, 1, #Layout.floors)
	return { part = part, box = box, floor = floor, cap = cap, footing = footing }
end

function Paving.collect(world: Instance, footingsOnly: boolean?): Surfaces
	local geometry = assert(world:FindFirstChild("Geometry"))
	local surfaces: Surfaces = {}
	for _, part in world:GetDescendants() do
		if
			not part:IsA("Part")
			or (part.Transparency >= 1 and part:GetAttribute("MapSurfaceCollider") ~= true)
		then
			continue
		end
		local cap = graded[part.Name] == true
			or part:GetAttribute("MapWalkway") == true
			or part:GetAttribute("MapCourt") == true
		local footing = part:GetAttribute("DecorFooting") == true
			or part.Name == "Board Retaining Foot"
			or (
				part.Parent ~= nil
				and part.Parent.Name == "BoardPlinth"
				and (part.Name == "Lower Approach Step" or part.Size.Z >= 1)
			)
		if footingsOnly and not footing then
			continue
		end
		if not (cap or footing or (part.CanCollide and part:IsDescendantOf(geometry))) then
			continue
		end
		local box = Bounds.part(part)
		if
			box.frame.UpVector.Y < 0.75 or (part.Shape ~= Enum.PartType.Block and not box.radius)
		then
			continue
		end
		table.insert(surfaces, surfaceOnFloor(part, box, cap, footing))
	end
	return surfaces
end

local function planeY(box: Bounds.Box, x: number, z: number): number
	local up = box.frame.UpVector
	local top = box.frame.Position + up * (box.size.Y / 2)
	return top.Y - (up.X * (x - top.X) + up.Z * (z - top.Z)) / up.Y
end

function Paving.spawnGround(surfaces: Surfaces, probe: Probe, point: Vector3): number?
	local highest = probe(point)
	for _, surface in surfaces do
		local box = surface.box
		if not surface.part.CanCollide or math.abs(box.frame.Y - point.Y) > 12 then
			continue
		end
		local y = planeY(box, point.X, point.Z)
		local relative = box.frame:PointToObjectSpace(Vector3.new(point.X, y, point.Z))
		local inside = if box.radius
			then Vector2.new(relative.X, relative.Z).Magnitude <= box.radius
			else math.abs(relative.X) <= box.size.X / 2 and math.abs(relative.Z) <= box.size.Z / 2
		if inside then
			highest = math.max(highest or -math.huge, y)
		end
	end
	return highest
end

function Paving.setSpawnHeights(world: Instance, surfaces: Surfaces, probe: Probe)
	for _, spawn in assert(world:FindFirstChild("Spawns")):GetChildren() do
		assert(spawn:IsA("BasePart"), spawn.Name)
		local y = assert(Paving.spawnGround(surfaces, probe, spawn.Position), spawn.Name)
		spawn.CFrame += Vector3.yAxis * (y + 0.42 - spawn.Position.Y)
	end
end

function Paving.grade(surfaces: Surfaces)
	for _, surface in surfaces do
		if not surface.cap then
			continue
		end
		local box = surface.box
		local half, center = Bounds.extent(box), box.frame.Position
		local profile = Layout.terrainProfile(surface.floor)
		local margin = FULL_MARGIN + SHOULDER
		for x = Heights.index(center.X - half.X - margin), Heights.index(center.X + half.X + margin + Heights.cell) do
			for z = Heights.index(center.Z - half.Z - margin), Heights.index(center.Z + half.Z + margin + Heights.cell) do
				local px, pz = Heights.coordinate(x), Heights.coordinate(z)
				local y = planeY(box, px, pz)
				local localTop = box.frame:PointToObjectSpace(Vector3.new(px, y, pz))
				local overhang = if box.radius
					then Vector2.new(localTop.X, localTop.Z).Magnitude - box.radius
					else math.max(
						math.abs(localTop.X) - box.size.X / 2,
						math.abs(localTop.Z) - box.size.Z / 2
					)
				local alpha = math.clamp((margin - overhang) / SHOULDER, 0, 1)
				if alpha > 0 then
					local ground = Heights.column(profile, x, z, true)
					Heights.cap(profile, x, z, ground + (y - GRADE_CLEARANCE - ground) * alpha)
				end
			end
		end
	end
end

function Paving.probe(subject: Instance?): Probe
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { subject or Workspace.Terrain }
	params.IgnoreWater = true
	return function(point: Vector3): number?
		local hit = Workspace:Raycast(point + Vector3.yAxis * 32, -Vector3.yAxis * 96, params)
		return if hit then hit.Position.Y else nil
	end
end

function Paving.highest(physical: Probe, visual: Probe): Probe
	return function(point: Vector3): number?
		local hit, model = physical(point), visual(point)
		return if hit and model then math.max(hit, model) else hit or model
	end
end

function Paving.mapProbe(world: Instance): Probe
	if world:GetAttribute("GroundMode") == "Mesh" then
		local geometry = assert(world:FindFirstChild("Geometry"))
		return Paving.highest(
			Paving.probe(assert(geometry:FindFirstChild("MapMesh"))),
			Layout.heightAt
		)
	end
	return Paving.probe()
end

local function sample(surface: Surface, inspect: (Vector3) -> (), edgesOnly: boolean?)
	local box = surface.box
	local width = math.max(0, box.size.X / 2 - 0.035)
	local length = math.max(0, box.size.Z / 2 - 0.035)
	local plane = box.frame * CFrame.new(0, box.size.Y / 2, 0)
	if box.radius then
		local radius = width
		local rings = math.max(1, math.ceil(radius / SAMPLE_STEP))
		if not edgesOnly then
			inspect(plane.Position)
		end
		for row = if edgesOnly then rings else 1, rings do
			local distance = row / rings * radius
			local count = math.max(8, math.ceil(distance * 2 * math.pi / SAMPLE_STEP))
			for column = 0, count - 1 do
				local angle = column / count * 2 * math.pi
				inspect(
					plane * Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
				)
			end
		end
	else
		local rows = math.max(2, math.ceil(length * 2 / SAMPLE_STEP))
		local columns = math.max(2, math.ceil(width * 2 / SAMPLE_STEP))
		for row = 0, rows do
			local z = (2 * row / rows - 1) * length
			local stride = if edgesOnly and row > 0 and row < rows then columns else 1
			for column = 0, columns, stride do
				inspect(plane * Vector3.new((2 * column / columns - 1) * width, 0, z))
			end
		end
	end
end

function Paving.repair(
	surfaces: Surfaces,
	probe: Probe,
	update: Update,
	allowance: number
): Surfaces
	local caps: { [number]: { [number]: { [number]: number } } } = { {}, {}, {} }
	local covered: Surfaces = {}
	for _, surface in surfaces do
		local floor = surface.floor
		local profile = Layout.terrainProfile(floor)
		local buried = false
		sample(surface, function(point)
			local terrain = probe(point)
			if not terrain or terrain <= point.Y - Paving.clearance then
				return
			end
			buried = true
			-- Adjacent columns contribute to the same smooth surface. Apply the
			-- largest observed correction once per column for this pass.
			local delta = terrain - point.Y + allowance
			local ix, iz = Heights.index(point.X), Heights.index(point.Z)
			for x = ix, ix + 1 do
				local row = caps[floor][x] or {}
				caps[floor][x] = row
				for z = iz, iz + 1 do
					local y = Heights.column(profile, x, z) - delta
					row[z] = math.min(row[z] or math.huge, y)
				end
			end
		end)
		if buried then
			table.insert(covered, surface)
		end
	end
	for floor, rows in caps do
		local profile = Layout.terrainProfile(floor)
		for x, row in rows do
			for z, y in row do
				Heights.cap(profile, x, z, y)
				update(floor, x, z)
			end
		end
	end
	return covered
end

function Paving.check(surfaces: Surfaces, probe: Probe, failures: { string }): number
	local count = 0
	for _, surface in surfaces do
		local minimum = math.huge
		local first: Vector3? = nil
		sample(surface, function(point)
			count += 1
			local terrain = probe(point)
			if terrain and point.Y - terrain < Paving.clearance - 0.0002 then
				if point.Y - terrain < minimum then
					minimum = point.Y - terrain
					first = point
				end
			end
		end)
		if first then
			table.insert(
				failures,
				string.format(
					"%s has %.2f studs of terrain clearance at %s",
					surface.part:GetFullName(),
					minimum,
					tostring(first)
				)
			)
		end
	end
	return count
end

local function extend(part: Part, box: Bounds.Box, depth: number, up: boolean)
	local direction = if up then 1 else -1
	if box.radius then
		local axis = Vector3.xAxis * math.sign(part.CFrame.RightVector.Y)
		part.Size += Vector3.xAxis * depth
		part.CFrame *= CFrame.new(axis * (direction * depth / 2))
	else
		part.Size += Vector3.yAxis * depth
		part.CFrame *= CFrame.new(0, direction * depth / 2, 0)
	end
end

function Paving.revealFootings(surfaces: Surfaces, probe: Probe)
	for _, surface in surfaces do
		local part, box = surface.part, surface.box
		if not surface.footing or not part:IsA("Part") then
			continue
		end
		local buried = 0
		sample(surface, function(point)
			local ground = probe(point)
			if ground then
				buried = math.max(buried, ground - point.Y + Paving.clearance)
			end
		end)
		if buried > 0 then
			extend(part, box, (buried + 0.08) * box.frame.UpVector.Y, true)
		end
	end
end

function Paving.checkFields(world: Instance, probe: Probe, failures: { string }): number
	local fields: Surfaces = {}
	for _, part in assert(world:FindFirstChild("Fields")):GetChildren() do
		assert(part:IsA("BasePart"), part.Name)
		if part.CFrame.UpVector.Y < 0.9999 then
			table.insert(failures, part.Name .. " has a tilted collection plane")
		end
		table.insert(fields, surfaceOnFloor(part, Bounds.part(part), false, false))
	end
	return Paving.check(fields, probe, failures)
end

function Paving.support(surfaces: Surfaces, probe: Probe)
	for _, surface in surfaces do
		local part, box = surface.part, surface.box
		if not part:IsA("Part") or not (surface.cap or surface.footing) then
			continue
		end
		local gap = 0
		local normal = box.frame.UpVector.Y
		local thickness = box.size.Y / normal
		sample(surface, function(point)
			local terrain = probe(point)
			if terrain then
				gap = math.max(gap, point.Y - thickness - terrain)
			end
		end, true)
		-- Keep the finished height and extend the existing masonry downward so
		-- the terrain can meet it all the way around a graded shoulder.
		if gap > MAX_GAP and gap < 15 then
			extend(part, box, (gap + 0.3) * normal, false)
		end
	end
end

return Paving
