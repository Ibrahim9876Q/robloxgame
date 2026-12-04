--!strict

local Bounds = require(script.Parent.MapBounds)
local Layout = require(script.Parent.Layout)

local Coverage = {}
type Grid = Bounds.Grid
local WATERFALL = Vector3.new(20, 23, 15)

local function footprint(frame: CFrame, size: Vector3): Bounds.Box
	return Bounds.footprint({ frame = frame, size = size })
end

function Coverage.frame(
	floor: number,
	point: Vector3,
	face: Vector3,
	size: Vector3,
	maxGrade: number?
): CFrame?
	local ground = Layout.heightOnFloor(floor, point)
	if not ground then
		return nil
	end
	local foot = Vector3.new(point.X, ground, point.Z)
	local frame = CFrame.lookAt(foot, foot + face)
	local right = frame.RightVector
	local back = -frame.LookVector
	local function rise(axis: Vector3, length: number): number?
		local opposite = Layout.heightOnFloor(floor, foot - axis * length)
		local ahead = Layout.heightOnFloor(floor, foot + axis * length)
		return if ahead and opposite then (ahead - opposite) / (length * 2) else nil
	end
	local gx, gz = rise(right, size.X / 2), rise(back, size.Z / 2)
	if
		not gx
		or not gz
		or math.sqrt(gx * gx + gz * gz) > (maxGrade or (if size.Y <= 4 then 0.54 else 0.29))
	then
		return nil
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local corner = frame * Vector3.new(x * (size.X / 2 + 0.8), 0, z * (size.Z / 2 + 0.8))
			local height = Layout.heightOnFloor(floor, corner)
			local tangent = ground
				+ (corner - foot):Dot(right) * gx
				+ (corner - foot):Dot(back) * gz
			if not height or math.abs(height - tangent) > (if size.Y <= 4 then 0.95 else 1.3) then
				return nil
			end
		end
	end
	return frame
end

local function closest(districts: { Layout.Island }, point: Vector3): Layout.Island
	local nearest, minimum = districts[1], math.huge
	for _, island in districts do
		local delta = point - island.center
		local distance = Vector2.new(delta.X, delta.Z).Magnitude - island.radius * 0.34
		if distance < minimum then
			nearest, minimum = island, distance
		end
	end
	return nearest
end

function Coverage.bankSlots(
	grids: { Grid },
	floor: number,
	all: { [string]: { Layout.Slot } },
	districts: { Layout.Island }
)
	local basin = Layout.basin(floor)
	local first: Vector3? = nil
	for i = 1, 24 do
		local angle = i * 2.399963
		local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local point = basin.center + outward * (basin.radius + 12.5 + (i % 2) * 4.8)
		if first and outward:Dot(first) > -0.15 then
			continue
		end
		local frame = Coverage.frame(floor, point, -outward, WATERFALL, 0.42)
		if frame then
			local slot: Layout.Slot =
				{ cframe = frame, size = WATERFALL, kind = "cluster", style = "waterfall" }
			if not Bounds.occupied(grids[floor], footprint(slot.cframe, slot.size)) then
				table.insert(all[closest(districts, point).id], table.freeze(slot))
				Bounds.reserve(grids[floor], Bounds.footprint(footprint(frame, WATERFALL), 3))
				if first then
					return
				end
				first = outward
			end
		end
	end
end

local groups = {
	{ style = "grove", size = Vector3.new(31, 26, 29) },
	{ style = "crag", size = Vector3.new(23, 20, 20) },
	{ style = "ruin", size = Vector3.new(23, 18, 17) },
}

function Coverage.fill(grids: { Grid }, all: { [string]: { Layout.Slot } })
	for floor, level in Layout.floors do
		local districts: { Layout.Island } = {}
		local occupied: Grid = {}
		for _, island in Layout.islands() do
			if island.floor == floor then
				table.insert(districts, island)
				for _, slot in all[island.id] do
					local gap = if slot.kind == "lantern" then 2 else 11
					Bounds.reserve(
						occupied,
						Bounds.footprint(footprint(slot.cframe, slot.size), gap)
					)
				end
			end
		end

		local placed = 0
		for ring = 1, 2 do
			for i = 0, 13 do
				local angle = (i + ring * 0.33) * (math.pi * 2 / 14) + floor * 0.86
				local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local radius = level.radius * (if ring == 1 then 0.60 else 0.80)
				local point = level.center + direction * radius
				local group = groups[(i + ring + floor) % #groups + 1]
				local frame = Coverage.frame(floor, point, -direction, group.size)
				if not frame then
					continue
				end
				local box = footprint(frame, group.size)
				if Bounds.occupied(grids[floor], box) or Bounds.occupied(occupied, box) then
					continue
				end
				local nearest = closest(districts, point)
				local slot: Layout.Slot =
					{ cframe = frame, size = group.size, kind = "cluster", style = group.style }
				table.insert(all[nearest.id], table.freeze(slot))
				Bounds.reserve(grids[floor], Bounds.footprint(box, 3))
				Bounds.reserve(occupied, Bounds.footprint(box, 21))
				placed += 1
				if placed >= 9 then
					break
				end
			end
			if placed >= 9 then
				break
			end
		end
	end
end

return Coverage
