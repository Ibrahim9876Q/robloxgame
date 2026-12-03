--!strict
-- Refs 14–15 put the two plates at approach eye level. Each world plate is
-- 12x9 studs with its bottom four studs over the circle. The plates move
-- sideways or toward the approach to clear nearby boards.
local AltarPanelLayout = {
	SIZE = Vector3.new(12, 9, 0.1),
}

export type Bounds = { frame: CFrame, size: Vector3 }
type Box = { low: Vector3, high: Vector3 }
type Projection = { low: Vector2, high: Vector2 }
type Obstacle = { box: Box, views: { [number]: Projection } }

local WORLD_GAP = 0.7
local VIEW_GAP = 0.014
local APPROACH_DEPTH = 30
local EYE_HEIGHT = 5.2
local PANEL_HEIGHT = 4 + AltarPanelLayout.SIZE.Y * 0.5
local PANEL_DEPTH = -3
local EYE_OFFSETS = { 0, -7, 7 }
local panelOffsets: { { x: number, z: number, score: number } } = {}
for _, x in { 0, 2.5, -1.5, 5, -3.5, 7.5, 10 } do
	for _, z in { 0, -3.5, 3, -7, 6, -10.5, -14 } do
		table.insert(panelOffsets, {
			x = x,
			z = z,
			score = math.abs(x) + math.abs(z) * 0.72 + math.max(0, z) * 0.45,
		})
	end
end
table.sort(panelOffsets, function(a, b)
	return a.score < b.score
end)

local function abs(vector: Vector3): Vector3
	return Vector3.new(math.abs(vector.X), math.abs(vector.Y), math.abs(vector.Z))
end

local function boxFor(bounds: Bounds): Box
	local frame, half = bounds.frame, bounds.size * 0.5
	local extent = abs(frame.RightVector) * half.X
		+ abs(frame.UpVector) * half.Y
		+ abs(frame.LookVector) * half.Z
	return { low = frame.Position - extent, high = frame.Position + extent }
end

local function project(bounds: Bounds, view: CFrame): Projection?
	local low = Vector2.new(math.huge, math.huge)
	local high = -low
	local half = bounds.size * 0.5
	for _, x in { -half.X, half.X } do
		for _, y in { -half.Y, half.Y } do
			for _, z in { -half.Z, half.Z } do
				local point = view:PointToObjectSpace(bounds.frame * Vector3.new(x, y, z))
				local depth = -point.Z
				if depth <= 1 then
					return nil
				end
				local px, py = point.X / depth, point.Y / depth
				low = Vector2.new(math.min(low.X, px), math.min(low.Y, py))
				high = Vector2.new(math.max(high.X, px), math.max(high.Y, py))
			end
		end
	end
	return { low = low, high = high }
end

local function prepare(bounds: Bounds, views: { CFrame }): Obstacle
	local projections: { [number]: Projection } = {}
	for index, view in views do
		local projection = project(bounds, view)
		if projection then
			projections[index] = projection
		end
	end
	return { box = boxFor(bounds), views = projections }
end

local function overlaps(
	aLow: number,
	aHigh: number,
	bLow: number,
	bHigh: number,
	margin: number
): boolean
	return aLow < bHigh + margin and bLow < aHigh + margin
end

local function isClear(candidate: Obstacle, obstacles: { Obstacle }): boolean
	local a = candidate.box
	for _, obstacle in obstacles do
		local b = obstacle.box
		if
			overlaps(a.low.X, a.high.X, b.low.X, b.high.X, WORLD_GAP)
			and overlaps(a.low.Z, a.high.Z, b.low.Z, b.high.Z, WORLD_GAP)
			and overlaps(a.low.Y, a.high.Y, b.low.Y, b.high.Y, WORLD_GAP)
		then
			return false
		end
		for index, pose in candidate.views do
			local other = obstacle.views[index]
			if
				other
				and overlaps(pose.low.X, pose.high.X, other.low.X, other.high.X, VIEW_GAP)
				and overlaps(pose.low.Y, pose.high.Y, other.low.Y, other.high.Y, VIEW_GAP)
			then
				return false
			end
		end
	end
	return true
end

local function placeSide(
	frame: CFrame,
	radius: number,
	side: number,
	views: { CFrame },
	obstacles: { Obstacle }
): CFrame?
	local approach = views[1].Position
	for _, offset in panelOffsets do
		local center = frame
			* Vector3.new(side * (radius + 3.5 + offset.x), PANEL_HEIGHT, PANEL_DEPTH + offset.z)
		local face = CFrame.lookAt(center, Vector3.new(approach.X, center.Y, approach.Z))
		if isClear(prepare({ frame = face, size = AltarPanelLayout.SIZE }, views), obstacles) then
			return face
		end
	end
	return nil
end

function AltarPanelLayout.place(
	frame: CFrame,
	radius: number,
	boards: { Bounds }
): (CFrame?, CFrame?)
	local views: { CFrame } = {}
	local target = frame.Position + Vector3.yAxis * EYE_HEIGHT
	for _, offset in EYE_OFFSETS do
		local eye = frame * Vector3.new(offset, EYE_HEIGHT, -APPROACH_DEPTH)
		table.insert(views, CFrame.lookAt(eye, target))
	end
	local overview = frame * Vector3.new(0, 8, -50)
	table.insert(views, CFrame.lookAt(overview, target))
	local obstacles: { Obstacle } = {}
	for _, board in boards do
		table.insert(obstacles, prepare(board, views))
	end
	-- Positive local X is the visitor's left when seen from the altar's front.
	local left = placeSide(frame, radius, 1, views, obstacles)
	if left then
		table.insert(obstacles, prepare({ frame = left, size = AltarPanelLayout.SIZE }, views))
	end
	return left, placeSide(frame, radius, -1, views, obstacles)
end

return AltarPanelLayout
