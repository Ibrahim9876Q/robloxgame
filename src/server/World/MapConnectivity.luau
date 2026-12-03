--!strict
local Bounds = require(script.Parent.MapBounds)

local Connectivity = {}
type Box = Bounds.Box
type Surface = { part: BasePart, box: Box, extent: Vector3 }

local STEP_HEIGHT = 1.65
local END_TOLERANCE = 0.34

local function surfaceY(box: Box, x: number, z: number): number?
	local pose = box.frame
	local up = pose.UpVector
	local top = pose.Position + up * (box.size.Y / 2)
	local y = top.Y - (up.X * (x - top.X) + up.Z * (z - top.Z)) / up.Y
	local rel = pose:PointToObjectSpace(Vector3.new(x, y, z))
	local half = box.size / 2
	local radius = box.radius
	if radius then
		if Vector2.new(rel.X, rel.Z).Magnitude > radius + END_TOLERANCE then
			return nil
		end
	elseif math.abs(rel.X) > half.X + END_TOLERANCE or math.abs(rel.Z) > half.Z + END_TOLERANCE then
		return nil
	end
	return y
end

local function closest(box: Box, point: Vector3): Vector3
	local pose = box.frame
	local offset = pose:PointToObjectSpace(Vector3.new(point.X, pose.Y, point.Z))
	local half = box.size / 2
	local radius = box.radius
	if radius then
		return pose * (offset * math.min(1, radius / math.max(offset.Magnitude, 0.01)))
	end
	return pose
		* Vector3.new(
			math.clamp(offset.X, -half.X, half.X),
			0,
			math.clamp(offset.Z, -half.Z, half.Z)
		)
end

local function joins(a: Surface, b: Surface): boolean
	local pa, pb = a.box.frame.Position, b.box.frame.Position
	local slack = STEP_HEIGHT + END_TOLERANCE
	if math.abs(pa.Y - pb.Y) > (a.extent.Y + b.extent.Y + slack) then
		return false
	end
	local left = math.max(pa.X - a.extent.X, pb.X - b.extent.X) - END_TOLERANCE
	local right = math.min(pa.X + a.extent.X, pb.X + b.extent.X) + END_TOLERANCE
	local near = math.max(pa.Z - a.extent.Z, pb.Z - b.extent.Z) - END_TOLERANCE
	local far = math.min(pa.Z + a.extent.Z, pb.Z + b.extent.Z) + END_TOLERANCE
	if right < left or far < near then
		return false
	end
	local function sameLevel(x: number, z: number): boolean
		local highA, highB = surfaceY(a.box, x, z), surfaceY(b.box, x, z)
		return highA ~= nil and highB ~= nil and math.abs(highA - highB) <= slack
	end
	local endA, endB = closest(a.box, pb), closest(b.box, pa)
	if sameLevel(endA.X, endA.Z) or sameLevel(endB.X, endB.Z) then
		return true
	end
	local across = math.max(1, math.ceil((right - left) / 3))
	local along = math.max(1, math.ceil((far - near) / 3))
	for row = 0, along do
		local z = near + (far - near) * row / along
		for column = 0, across do
			local x = left + (right - left) * column / across
			if sameLevel(x, z) then
				return true
			end
		end
	end
	return false
end

function Connectivity.check(world: Instance, parts: { BasePart }, failures: { string }): number
	local surfaces: { Surface } = {}
	local queue: { number } = {}
	local reached: { [number]: boolean } = {}
	for _, part in parts do
		if not part.CanCollide or part.Transparency >= 1 then
			continue
		end
		local box = Bounds.part(part)
		if box.frame.UpVector.Y < 0.7 then
			continue
		end
		table.insert(surfaces, { part = part, box = box, extent = Bounds.extent(box) })
		if part.Name == "Island Surface" and part:FindFirstAncestor("Arrival Plaza") then
			reached[#surfaces] = true
			table.insert(queue, #surfaces)
		end
	end
	assert(#queue == 3, "Expected a walkable arrival plaza on each floor")
	local head = 1
	while head <= #queue do
		local current = surfaces[queue[head]]
		head += 1
		for index, other in surfaces do
			if not reached[index] and joins(current, other) then
				reached[index] = true
				table.insert(queue, index)
			end
		end
	end
	for index, surface in surfaces do
		if not reached[index] then
			table.insert(
				failures,
				surface.part:GetFullName() .. " has no walkable route from its plaza"
			)
		end
	end

	local function supported(point: Vector3, minimum: number, maximum: number): boolean
		for index in reached do
			local height = surfaceY(surfaces[index].box, point.X, point.Z)
			if height and point.Y - height >= minimum and point.Y - height <= maximum then
				return true
			end
		end
		return false
	end
	local spawns = assert(world:FindFirstChild("Spawns"), "Missing spawn container")
	for _, marker in spawns:GetChildren() do
		assert(marker:IsA("BasePart"), "Invalid spawn marker")
		if not supported(marker.Position, -0.75, 1.5) then
			table.insert(failures, marker:GetFullName() .. " is outside reachable ground")
		end
	end
	local lifts = assert(world:FindFirstChild("Lifts"), "Missing lifts")
	for _, stop in lifts:GetChildren() do
		local landing = stop:GetAttribute("ToCFrame")
		assert(typeof(landing) == "CFrame", stop.Name)
		if not supported(landing.Position, 2.0, 4.8) then
			table.insert(failures, stop.Name .. " has no reachable floor at its landing")
		end
	end
	return #surfaces
end

return Connectivity
