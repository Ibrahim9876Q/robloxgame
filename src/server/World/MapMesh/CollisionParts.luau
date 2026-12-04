--!strict

local CollectionService = game:GetService("CollectionService")
local Layout = require(script.Parent.Parent.Layout)
local Bounds = require(script.Parent.Parent.MapBounds)

local Collision = {}
export type Probe = (Vector3) -> number?
export type Result = { heightAt: Probe, tiles: number, parts: number }
local THICKNESS = 0.18
local BIN = 16
local PART_LIMIT = 3900
local COLORS = {
	Color3.fromRGB(84, 72, 129),
	Color3.fromRGB(71, 96, 145),
	Color3.fromRGB(92, 76, 151),
}
type Slab = { center: Vector3, frame: CFrame, half: Vector3, vertical: Vector3, extent: Vector3 }
type Grid = { [number]: { [number]: { Slab } } }

local function topY(slab: Slab, position: Vector3): number?
	if
		math.abs(position.X - slab.center.X) > slab.extent.X + 0.00008
		or math.abs(position.Z - slab.center.Z) > slab.extent.Z + 0.00008
	then
		return nil
	end
	local at = slab.frame:PointToObjectSpace(Vector3.new(position.X, slab.center.Y, position.Z))
	local h, d = slab.half, slab.vertical
	local lid = (h.Y - at.Y) / d.Y
	if math.abs(at.X + d.X * lid) <= h.X and math.abs(at.Z + d.Z * lid) <= h.Z then
		return slab.center.Y + lid
	end
	local enter, leave = -math.huge, math.huge
	for axis = 1, 3 do
		local o = if axis == 1 then at.X elseif axis == 2 then at.Y else at.Z
		local v = if axis == 1 then d.X elseif axis == 2 then d.Y else d.Z
		local half = if axis == 1 then h.X elseif axis == 2 then h.Y else h.Z
		if math.abs(v) < 0.00001 then
			if math.abs(o) > half + 0.00008 then
				return nil
			end
		else
			local a, b = (-half - o) / v, (half - o) / v
			enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
		end
	end
	return if leave >= enter - 0.00008 then slab.center.Y + leave else nil
end

local function indexSlab(grid: Grid, box: Bounds.Box, extent: Vector3)
	local center = box.frame.Position
	local slab: Slab = {
		center = center,
		frame = box.frame,
		half = box.size / 2,
		vertical = box.frame:VectorToObjectSpace(Vector3.yAxis),
		extent = extent,
	}
	for x = math.floor((center.X - extent.X - 0.001) / BIN), math.floor((center.X + extent.X + 0.001) / BIN) do
		local row = grid[x] or {}
		grid[x] = row
		for z = math.floor((center.Z - extent.Z - 0.001) / BIN), math.floor((center.Z + extent.Z + 0.001) / BIN) do
			local cell = row[z] or {}
			row[z] = cell
			table.insert(cell, slab)
		end
	end
end

local function checkShaft(floor: number, center: Vector3, extent: Vector3, name: string)
	for index, site in Layout.liftSites do
		if floor == index or floor == index + 1 then
			local overlaps = math.abs(center.X - site.X) < Layout.liftHalf + extent.X - 0.003
				and math.abs(center.Z - site.Y) < Layout.liftHalf + extent.Z - 0.003
			assert(not overlaps, `{name} spans lift {index}`)
		end
	end
end

function Collision.build(folder: Instance, model: Model): Result
	local grids: { Grid } = { {}, {}, {} }
	local tiles, parts = 0, 0
	local present = {}
	for _, module in folder:GetChildren() do
		local floor = tonumber(module.Name:match("^floor([123])_collision%d+$"))
		if not floor or not module:IsA("ModuleScript") then
			continue
		end
		local loaded, tile = pcall(require, module)
		assert(loaded, tostring(tile))
		assert(tile.floor == floor and #tile.boxes > 0 and #tile.boxes % 7 == 0, module.Name)
		local values: { number } = tile.boxes
		present[floor] = true
		tiles += 1
		for i = 1, #values, 7 do
			local x, y, z = values[i], values[i + 1], values[i + 2]
			local width, depth, sx, sz = values[i + 3], values[i + 4], values[i + 5], values[i + 6]
			assert(
				width > 0
					and depth > 0
					and math.abs(x) < 480
					and math.abs(z) < 480
					and math.abs(y - Layout.floors[floor].center.Y) < 85
					and sx * sx + sz * sz < 0.44,
				module.Name
			)
			local right, up = Vector3.new(1, sx, 0).Unit, Vector3.new(-sx, 1, -sz).Unit
			local frame = CFrame.fromMatrix(Vector3.new(x, y, z), right, up)
				* CFrame.new(0, -THICKNESS / 2, 0)
			local box: Bounds.Box = { frame = frame, size = Vector3.new(width, THICKNESS, depth) }
			local extent = Bounds.extent(box)
			checkShaft(floor, frame.Position, extent, module.Name)
			indexSlab(grids[floor], box, extent)
			local part = Instance.new("Part")
			part.Name = module.Name
			part.Size, part.CFrame = box.size, frame
			part.Anchored, part.CanCollide, part.CanQuery = true, true, true
			part.Transparency, part.CanTouch, part.CastShadow = 1, false, false
			part.Material, part.Color = Enum.Material.Slate, COLORS[floor]
			part:SetAttribute("MapMeshChunk", true)
			part:SetAttribute("MapCollisionTile", true)
			part:SetAttribute("Floor", floor)
			CollectionService:AddTag(part, "BakedMapFallback")
			part.Parent = model
			parts += 1
			assert(parts <= PART_LIMIT, "Polygon collision part budget exceeded")
			if parts % 180 == 0 then
				task.wait()
			end
		end
	end
	assert(present[1] and present[2] and present[3], "Collision data is missing a floor")
	return {
		tiles = tiles,
		parts = parts,
		heightAt = function(point)
			local floor = math.clamp(math.round(point.Y / 220) + 1, 1, #Layout.floors)
			local row = grids[floor][math.floor(point.X / BIN)]
			local cell = row and row[math.floor(point.Z / BIN)]
			local top: number? = nil
			if cell then
				for _, slab in cell do
					local height = topY(slab, point)
					if height then
						top = math.max(top or -math.huge, height)
					end
				end
			end
			return top
		end,
	}
end

return Collision
