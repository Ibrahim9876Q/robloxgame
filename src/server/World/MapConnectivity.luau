--!strict

local Bounds = require(script.Parent.MapBounds)
local Layout = require(script.Parent.Layout)
local Mountain = require(script.Parent.FloorTwoLayout)
local Paths = require(script.Parent.MapPaths)
local Paving = require(script.Parent.TerrainPaving)

local Connectivity = {}
local CELL = 16
local GRID = 8
local EPS = 0.003
local MAX_GRADE = math.tan(math.rad(35))
local MIN_NORMAL = math.cos(math.rad(35))
local STRIDE = 129

type Surface = { box: Bounds.Box, walkway: boolean }
type Index = { [number]: { [number]: { Surface } } }

local function surfaceY(surface: Surface, x: number, z: number): number?
	local box = surface.box
	local frame, size = box.frame, box.size
	local up = frame.UpVector
	local origin = frame.Position + up * (size.Y / 2)
	local y = origin.Y - (up.X * (x - origin.X) + up.Z * (z - origin.Z)) / up.Y
	local point = frame:PointToObjectSpace(Vector3.new(x, y, z))
	if box.radius then
		if Vector2.new(point.X, point.Z).Magnitude <= box.radius + EPS then
			return y
		end
	elseif math.abs(point.X) <= size.X / 2 + EPS and math.abs(point.Z) <= size.Z / 2 + EPS then
		return y
	end
	return nil
end

local function buildIndex(parts: { BasePart }, failures: { string }): { Index }
	local indices: { Index } = { {}, {}, {} }
	for _, part in parts do
		if
			not part.CanCollide
			or (part.Transparency >= 1 and part:GetAttribute("MapSurfaceCollider") ~= true)
			or part:GetAttribute("MapMeshChunk") == true
		then
			continue
		end
		local box = Bounds.part(part)
		local normal = box.frame.UpVector.Y
		if normal < MIN_NORMAL - 0.0001 then
			if part:GetAttribute("MapWalkway") == true then
				table.insert(
					failures,
					string.format(
						"%s has a %.1f degree walkable slope at %s",
						part:GetFullName(),
						math.deg(math.acos(normal)),
						tostring(part.Position)
					)
				)
			end
			continue
		end
		local center = box.frame.Position
		local floor = math.clamp(math.floor(center.Y / 220 + 0.5) + 1, 1, #indices)
		local index = indices[floor]
		local surface = {
			box = box,
			walkway = part:GetAttribute("MapWalkway") == true,
		}
		local half = Bounds.extent(box)
		for x = math.floor((center.X - half.X - EPS) / CELL), math.floor((center.X + half.X + EPS) / CELL) do
			local column = index[x] or {}
			index[x] = column
			for z = math.floor((center.Z - half.Z - EPS) / CELL), math.floor((center.Z + half.Z + EPS) / CELL) do
				local cell = column[z] or {}
				column[z] = cell
				table.insert(cell, surface)
			end
		end
	end
	return indices
end

local function heightAt(index: Index, floor: number, point: Vector3, pavingOnly: boolean?): number?
	local column = index[math.floor(point.X / CELL)]
	local cell = column and column[math.floor(point.Z / CELL)]
	local highest = if pavingOnly then nil else Layout.heightOnFloor(floor, point)
	if not cell then
		return highest
	end
	for _, surface in cell do
		if pavingOnly and not surface.walkway then
			continue
		end
		local height = surfaceY(surface, point.X, point.Z)
		if height and (not highest or height > highest) then
			highest = height
		end
	end
	return highest
end

local function gridKey(x: number, z: number): number
	return x * STRIDE + z
end

local function flood(
	index: Index,
	floor: number,
	failures: { string }
): ({ [number]: number }, number)
	local level = Layout.floors[floor]
	local heights: { [number]: number } = {}
	local extent = math.ceil((level.radius + 28) / GRID)
	for x = -extent, extent do
		for z = -extent, extent do
			local query = Vector3.new(x * GRID, level.center.Y, z * GRID)
			local height = heightAt(index, floor, query)
			if height then
				heights[gridKey(x, z)] = height
			end
		end
	end
	assert(heights[0], "Missing central ground")
	local reachable = { [0] = heights[0] }
	local queue = { Vector2.zero }
	local directions = { Vector2.xAxis, -Vector2.xAxis, Vector2.yAxis, -Vector2.yAxis }
	local head = 1
	while head <= #queue do
		local current = queue[head]
		local currentKey = gridKey(current.X, current.Y)
		head += 1
		for _, direction in directions do
			local nextPoint = current + direction
			local nextKey = gridKey(nextPoint.X, nextPoint.Y)
			local height = heights[nextKey]
			if
				height
				and not reachable[nextKey]
				and math.abs(height - reachable[currentKey]) <= GRID * MAX_GRADE + EPS
			then
				local mid = (current + nextPoint) * GRID / 2
				if heightAt(index, floor, Vector3.new(mid.X, level.center.Y, mid.Y)) then
					reachable[nextKey] = height
					table.insert(queue, nextPoint)
				end
			end
		end
	end
	-- Cliffs and tall terrain outcrops may be intentionally too steep.
	-- The flood must cover the floor and each authored arrival still checks reach.
	if #queue < 700 then
		table.insert(failures, `Floor {floor} has too little linked walkable ground`)
	end
	return reachable, #queue
end

local function activeAt(reachable: { [number]: number }, point: Vector3): boolean
	local x, z = math.round(point.X / GRID), math.round(point.Z / GRID)
	for a = x - 1, x + 1 do
		for b = z - 1, z + 1 do
			if reachable[gridKey(a, b)] ~= nil then
				return true
			end
		end
	end
	return false
end

local function checkRoutes(world: Instance, indices: { Index }, failures: { string })
	local routes = 0
	for _, item in assert(world:FindFirstChild("Geometry")):GetDescendants() do
		local id = item:GetAttribute("MapRoute")
		if typeof(id) ~= "string" then
			continue
		end
		local from, to = item:GetAttribute("RouteStart"), item:GetAttribute("RouteEnd")
		local bend = item:GetAttribute("RouteBend")
		assert(
			typeof(from) == "Vector3"
				and typeof(to) == "Vector3"
				and typeof(bend) == "number"
				and math.abs(bend) >= 10,
			id
		)
		local floor = Layout.district(id).floor
		local index = indices[floor]
		local count = math.ceil((to - from).Magnitude / 0.75)
		local previous: number? = nil
		local buried = 0
		for step = 0, count do
			local point = Paths.point(from, to, bend, step / count)
			local height = heightAt(index, floor, point)
			if not height or (previous and math.abs(height - previous) > 1.65) then
				table.insert(
					failures,
					id .. " has a gap or high riser along its approach at " .. tostring(point)
				)
				break
			end
			previous = height
			local stone = heightAt(index, floor, point, true)
			local ground = Layout.heightOnFloor(floor, point)
			if not stone or (ground and ground - stone > 0.065) then
				buried += 1
			end
		end
		if buried > math.max(2, count * 0.11) then
			table.insert(
				failures,
				`{id} has missing or buried paving at {buried} of {count + 1} samples`
			)
		end
		routes += 1
	end
	assert(routes == #Layout.islands() - 3 - #Mountain.terraces, "Missing district approaches")
end

local function checkMountain(index: Index, failures: { string })
	for segment, terrace in Mountain.terraces do
		local previous = Mountain.point(segment, 0)
		local start = previous
		local count = math.ceil((Mountain.point(segment, 1) - start).Magnitude / 1.5)
		for step = 0, count do
			local point = Mountain.point(segment, step / count)
			local ahead = Mountain.point(segment, math.min(1, (step + 1) / count))
			local tangent = if step == count then point - previous else ahead - point
			local side = tangent.Unit:Cross(Vector3.yAxis) * Mountain.width * 0.35
			local valid = true
			for _, position in { point, point - side, point + side } do
				local height = heightAt(index, Mountain.floor, position, true)
				local ground = Layout.heightOnFloor(Mountain.floor, position)
				if
					not height
					or math.abs(height - position.Y) > 0.55
					or (ground and height < ground - 0.07)
				then
					valid = false
					break
				end
			end
			if not valid then
				table.insert(
					failures,
					`{terrace.title} incline is buried or discontinuous at {point}`
				)
				break
			end
			previous = point
		end
	end
end

local function checkLandforms(
	world: Instance,
	floor: number,
	probe: Paving.Probe,
	failures: { string }
)
	local geometry = assert(world:FindFirstChild("Geometry"))
	local level = assert(geometry:FindFirstChild("Floor" .. floor))
	local landscape = assert(level:FindFirstChild("Landscape Features"))
	local pool = landscape:FindFirstChild("Basin Water")
	assert(pool and pool:IsA("BasePart") and pool:GetAttribute("MapWater") == true, "Missing basin")

	local basin = Layout.basin(floor)
	local bottom = assert(Layout.heightOnFloor(floor, basin.center))
	if Layout.floors[floor].center.Y - bottom < 10 or pool.Position.Y - bottom < 1.5 then
		table.insert(failures, `Floor {floor} basin is too shallow`)
	end
	for index = 1, 24 do
		local angle = index * math.pi / 12
		local shore = basin.center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * basin.radius
		local y = assert(Layout.heightOnFloor(floor, shore))
		if pool.Position.Y + 0.12 >= y then
			table.insert(failures, `Floor {floor} water exceeds its bank`)
			break
		end
	end
	if floor == 3 then
		local mound = Layout.floors[floor].center + Vector3.new(-48, 0, -45)
		local y = -math.huge
		for _, dx in { -6, 0, 6 } do
			for _, dz in { -6, 0, 6 } do
				y = math.max(y, probe(mound + Vector3.new(dx, 0, dz)) or -math.huge)
			end
		end
		if y - mound.Y < 6 or not level:FindFirstChild("Arrival Court") then
			table.insert(failures, `Floor {floor} arrival is missing its garden terrace`)
		end
	end
end

function Connectivity.check(world: Instance, parts: { BasePart }, failures: { string }): number
	local indices = buildIndex(parts, failures)
	local probe = Paving.mapProbe(world)
	local reached: { { [number]: number } } = {}
	local totalSamples = 0
	for floor, index in indices do
		checkLandforms(world, floor, probe, failures)
		local grid, samples = flood(index, floor, failures)
		reached[floor] = grid
		totalSamples += samples
	end

	local spawns = assert(world:FindFirstChild("Spawns"), "Missing spawn anchors")
	local surfaces = Paving.collect(world)
	for _, island in Layout.islands() do
		if island.id == "hub_3" then
			continue
		end
		local marker = spawns:FindFirstChild(island.id)
		assert(marker and marker:IsA("BasePart"), island.id)
		local point, floor = marker.Position, island.floor
		local y = Paving.spawnGround(surfaces, probe, point)
		if not y or math.abs(point.Y - y - 0.42) > 0.1 or not activeAt(reached[floor], point) then
			table.insert(failures, island.id .. " spawn lacks reachable solid ground")
		end
	end

	for _, field in assert(world:FindFirstChild("Fields")):GetChildren() do
		assert(field:IsA("BasePart"), field.Name)
		local floor = math.clamp(math.floor(field.Position.Y / 220 + 0.5) + 1, 1, #indices)
		for _, x in { -0.47, 0, 0.47 } do
			for _, z in { -0.47, 0, 0.47 } do
				local point = field.CFrame
					* Vector3.new(field.Size.X * x, field.Size.Y / 2, field.Size.Z * z)
				local y = heightAt(indices[floor], floor, point)
				if not y or math.abs(point.Y - y) > 0.8 then
					table.insert(
						failures,
						field.Name
							.. " has a buried or unsupported collection tile at "
							.. tostring(point)
					)
				end
			end
		end
	end

	local pairsFound: { [string]: boolean } = {}
	local lifts = assert(world:FindFirstChild("Lifts"), "Missing lift anchors")
	for _, stop in lifts:GetChildren() do
		local from, to = stop:GetAttribute("From"), stop:GetAttribute("To")
		local landing, source = stop:GetAttribute("ToCFrame"), stop:GetAttribute("FromCFrame")
		assert(
			typeof(from) == "number"
				and typeof(to) == "number"
				and typeof(landing) == "CFrame"
				and typeof(source) == "CFrame",
			stop.Name
		)
		local name = string.format("Floor%dTo%d", from, to)
		assert(stop.Name == name and math.abs(from - to) == 1 and not pairsFound[name], stop.Name)
		pairsFound[name] = true
		local tip = source.Position - source.LookVector * 8.5
		for _, endpoint in
			{ { floor = to, point = landing.Position }, { floor = from, point = tip } }
		do
			local y = heightAt(indices[endpoint.floor], endpoint.floor, endpoint.point)
			local offset = if y then endpoint.point.Y - y else math.huge
			if
				offset < 2.8
				or offset > 4.5
				or not activeAt(reached[endpoint.floor], endpoint.point)
			then
				table.insert(failures, stop.Name .. " has an unsupported landing or entry")
			end
		end
		if
			Layout.heightOnFloor(from, source.Position)
			or Layout.heightOnFloor(to, source.Position)
		then
			table.insert(failures, stop.Name .. " shaft is covered by mainland ground")
		end
	end
	assert(
		pairsFound.Floor1To2
			and pairsFound.Floor2To1
			and pairsFound.Floor2To3
			and pairsFound.Floor3To2,
		"Lifts must connect all floors in both directions"
	)
	checkRoutes(world, indices, failures)
	checkMountain(indices[Mountain.floor], failures)
	return totalSamples
end

return Connectivity
