--!strict
-- Shared geometry queries for island placement and the Studio-free builder audit.

export type Box = { frame: CFrame, size: Vector3, radius: number? }

local Bounds = {}
local EPSILON = 0.04
local CELL = 36

export type Grid = { [number]: { [number]: { Box } } }

function Bounds.part(part: BasePart): Box
	local frame, size = part.CFrame, part.Size
	if
		part:IsA("Part")
		and part.Shape == Enum.PartType.Cylinder
		and math.abs(frame.RightVector.Y) > 0.999
		and math.abs(size.Y - size.Z) < EPSILON
	then
		return {
			frame = CFrame.new(frame.Position),
			size = Vector3.new(size.Y, size.X, size.Z),
			radius = size.Y / 2,
		}
	end
	return { frame = frame, size = size }
end

local function extents(frame: CFrame, half: Vector3): Vector3
	local x, y, z = frame.RightVector, frame.UpVector, frame.LookVector
	return Vector3.new(
		math.abs(x.X) * half.X + math.abs(y.X) * half.Y + math.abs(z.X) * half.Z,
		math.abs(x.Y) * half.X + math.abs(y.Y) * half.Y + math.abs(z.Y) * half.Z,
		math.abs(x.Z) * half.X + math.abs(y.Z) * half.Y + math.abs(z.Z) * half.Z
	)
end

function Bounds.extent(box: Box): Vector3
	return extents(box.frame, box.size / 2)
end

function Bounds.footprint(box: Box, clearance: number?): Box
	local grow = (clearance or 0) * 2
	local point = Vector3.new(box.frame.X, 0, box.frame.Z)
	local size, frame = box.size, box.frame
	if math.abs(frame.UpVector.Y) > 0.99 then
		local horizontal = frame.LookVector * Vector3.new(1, 0, 1)
		return {
			frame = CFrame.lookAt(point, point + horizontal),
			size = Vector3.new(size.X + grow, 2, size.Z + grow),
			radius = if box.radius then box.radius + grow / 2 else nil,
		}
	end
	local half = Bounds.extent(box)
	return { frame = CFrame.new(point), size = Vector3.new(half.X * 2 + grow, 2, half.Z * 2 + grow) }
end

function Bounds.group(root: Instance, frame: CFrame, omit: ((BasePart) -> boolean)?): Box
	local lo = Vector3.one * math.huge
	local hi = -lo
	local function include(part: BasePart)
		if omit and omit(part) then
			return
		end
		local pose = frame:ToObjectSpace(part.CFrame)
		local half = extents(pose, part.Size / 2)
		lo = lo:Min(pose.Position - half)
		hi = hi:Max(pose.Position + half)
	end
	if root:IsA("BasePart") then
		include(root)
	end
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			include(item)
		end
	end
	return { frame = frame * CFrame.new((lo + hi) / 2), size = hi - lo }
end

function Bounds.horizontalGap(point: Vector3, box: Box): number
	local radius = box.radius
	if radius then
		local offset = point - box.frame.Position
		return math.max(0, Vector2.new(offset.X, offset.Z).Magnitude - radius)
	end
	local pose = box.frame
	local relative = pose:PointToObjectSpace(Vector3.new(point.X, pose.Y, point.Z))
	local half = box.size / 2
	return Vector2.new(
		math.max(0, math.abs(relative.X) - half.X),
		math.max(0, math.abs(relative.Z) - half.Z)
	).Magnitude
end

function Bounds.overlaps(a: Box, b: Box, tolerance: number?): boolean
	local margin = tolerance or EPSILON
	local offset = b.frame.Position - a.frame.Position
	local ext = Bounds.extent(a) + Bounds.extent(b)
	if
		math.abs(offset.X) >= ext.X - margin
		or math.abs(offset.Y) >= ext.Y - margin
		or math.abs(offset.Z) >= ext.Z - margin
	then
		return false
	end

	-- All disc comparisons here use upright boxes. Test actual circular footprints.
	local radiusA, radiusB = a.radius, b.radius
	if radiusA and math.abs(b.frame.UpVector.Y) > 0.999 then
		return Bounds.horizontalGap(a.frame.Position, b) < radiusA - margin
	elseif radiusB and math.abs(a.frame.UpVector.Y) > 0.999 then
		return Bounds.horizontalGap(b.frame.Position, a) < radiusB - margin
	end

	local aAxes = { a.frame.RightVector, a.frame.UpVector, a.frame.LookVector }
	local bAxes = { b.frame.RightVector, b.frame.UpVector, b.frame.LookVector }
	local function separates(direction: Vector3): boolean
		if direction.Magnitude < 0.00001 then
			return false
		end
		local n = direction.Unit
		local span = math.abs(n:Dot(aAxes[1])) * a.size.X
			+ math.abs(n:Dot(aAxes[2])) * a.size.Y
			+ math.abs(n:Dot(aAxes[3])) * a.size.Z
			+ math.abs(n:Dot(bAxes[1])) * b.size.X
			+ math.abs(n:Dot(bAxes[2])) * b.size.Y
			+ math.abs(n:Dot(bAxes[3])) * b.size.Z
		return math.abs(offset:Dot(n)) >= span / 2 - margin
	end
	for _, x in aAxes do
		if separates(x) then
			return false
		end
		for _, y in bAxes do
			if separates(x:Cross(y)) then
				return false
			end
		end
	end
	for _, y in bAxes do
		if separates(y) then
			return false
		end
	end
	return true
end

local function cells(box: Box): (number, number, number, number)
	local point = box.frame.Position
	local half = Bounds.extent(box)
	return math.floor((point.X - half.X) / CELL),
		math.floor((point.X + half.X) / CELL),
		math.floor((point.Z - half.Z) / CELL),
		math.floor((point.Z + half.Z) / CELL)
end

function Bounds.reserve(grid: Grid, box: Box)
	local minX, maxX, minZ, maxZ = cells(box)
	for x = minX, maxX do
		local column = grid[x] or {}
		grid[x] = column
		for z = minZ, maxZ do
			local cell = column[z] or {}
			column[z] = cell
			table.insert(cell, box)
		end
	end
end

function Bounds.occupied(grid: Grid, box: Box): boolean
	local minX, maxX, minZ, maxZ = cells(box)
	for x = minX, maxX do
		local column = grid[x]
		if not column then
			continue
		end
		for z = minZ, maxZ do
			local cell = column[z]
			if not cell then
				continue
			end
			for _, other in cell do
				if Bounds.overlaps(box, other) then
					return true
				end
			end
		end
	end
	return false
end

return Bounds
