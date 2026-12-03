--!strict
local AltarPanelLayout = {
	SIZE = Vector3.new(12, 8.6, 0.1),
}

export type Bounds = { frame: CFrame, size: Vector3 }
type Box = { low: Vector3, high: Vector3 }
type Projection = { low: Vector2, high: Vector2, farDepth: number }
type Obstacle = { box: Box, views: { [number]: Projection } }

local WORLD_GAP = 1
local VIEW_GAP = 0.018
local APPROACH_DEPTH = 27
local EYE_HEIGHT = 5.2
local EYE_OFFSETS = { 0, -7, 7, -14, 14, -21, 21 }
local PANEL_OFFSETS = {
	Vector2.zero,
	Vector2.new(2.6, 0),
	Vector2.new(0, 3.5),
	Vector2.new(4.5, 2.5),
}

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
	local farDepth = 0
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
				farDepth = math.max(farDepth, depth)
			end
		end
	end
	return { low = low, high = high, farDepth = farDepth }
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

local function clearance(candidate: Obstacle, obstacles: { Obstacle }): number
	local rise = 0
	local a = candidate.box
	for _, obstacle in obstacles do
		local b = obstacle.box
		if
			overlaps(a.low.X, a.high.X, b.low.X, b.high.X, WORLD_GAP)
			and overlaps(a.low.Z, a.high.Z, b.low.Z, b.high.Z, WORLD_GAP)
			and overlaps(a.low.Y, a.high.Y, b.low.Y, b.high.Y, WORLD_GAP)
		then
			rise = math.max(rise, b.high.Y + WORLD_GAP - a.low.Y)
		end
		for index, pose in candidate.views do
			local other = obstacle.views[index]
			if
				other
				and overlaps(pose.low.X, pose.high.X, other.low.X, other.high.X, VIEW_GAP)
				and overlaps(pose.low.Y, pose.high.Y, other.low.Y, other.high.Y, VIEW_GAP)
			then
				-- A level approach view leaves depth unchanged as the panel rises.
				rise = math.max(rise, (other.high.Y + VIEW_GAP - pose.low.Y) * pose.farDepth)
			end
		end
	end
	return rise
end

local function placeSide(
	frame: CFrame,
	radius: number,
	side: number,
	views: { CFrame },
	obstacles: { Obstacle }
): CFrame
	local best = frame
	local bestCost = math.huge
	local approach = views[1].Position
	for _, offset in PANEL_OFFSETS do
		local center = frame
			* Vector3.new(side * (radius + 4 + offset.X), 12.9, radius + 6 + offset.Y)
		local face = CFrame.lookAt(center, Vector3.new(approach.X, center.Y, approach.Z))
		local rise = 0
		-- Each upward adjustment permanently clears at least one projected or physical overlap.
		for _ = 1, #obstacles * (#views + 1) do
			local extra = clearance(
				prepare(
					{ frame = face + Vector3.yAxis * rise, size = AltarPanelLayout.SIZE },
					views
				),
				obstacles
			)
			if extra <= 0 then
				break
			end
			rise += extra + 0.05
		end
		local cost = offset.Magnitude + rise * 1.8
		if cost < bestCost then
			best, bestCost = face + Vector3.yAxis * rise, cost
		end
		if bestCost == 0 then
			break
		end
	end
	return best
end

function AltarPanelLayout.place(frame: CFrame, radius: number, boards: { Bounds }): (CFrame, CFrame)
	local views: { CFrame } = {}
	local target = frame.Position + Vector3.yAxis * EYE_HEIGHT
	for _, offset in EYE_OFFSETS do
		local eye = frame * Vector3.new(offset, EYE_HEIGHT, -APPROACH_DEPTH)
		table.insert(views, CFrame.lookAt(eye, target))
	end
	local obstacles: { Obstacle } = {}
	for _, board in boards do
		table.insert(obstacles, prepare(board, views))
	end
	-- Positive local X is the visitor's left when seen from the altar's front.
	local left = placeSide(frame, radius, 1, views, obstacles)
	table.insert(obstacles, prepare({ frame = left, size = AltarPanelLayout.SIZE }, views))
	return left, placeSide(frame, radius, -1, views, obstacles)
end

return AltarPanelLayout
