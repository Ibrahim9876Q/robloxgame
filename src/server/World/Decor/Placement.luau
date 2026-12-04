--!strict

local Bounds = require(script.Parent.Parent.MapBounds)

local Placement = {}
type Box = Bounds.Box
export type Height = (Vector3) -> number?
type Entry = { box: Box, lo: Vector3, hi: Vector3 }
export type Index = { [number]: { [number]: { Entry } } }

local CELL = 32
local V = Vector3.new

function Placement.volume(box: Box, sideClearance: number, below: number, above: number): Box
	return {
		frame = box.frame + Vector3.yAxis * ((above - below) / 2),
		size = box.size + V(sideClearance * 2, above + below, sideClearance * 2),
		radius = if box.radius then box.radius + sideClearance else nil,
	}
end

function Placement.insert(index: Index, box: Box)
	local radius = Bounds.extent(box)
	local lo, hi = box.frame.Position - radius, box.frame.Position + radius
	local entry = { box = box, lo = lo, hi = hi }
	for x = math.floor(lo.X / CELL), math.floor(hi.X / CELL) do
		local row = index[x]
		if not row then
			row = {}
			index[x] = row
		end
		for z = math.floor(lo.Z / CELL), math.floor(hi.Z / CELL) do
			local cell = row[z]
			if not cell then
				cell = {}
				row[z] = cell
			end
			table.insert(cell, entry)
		end
	end
end

function Placement.blocked(index: Index, box: Box): boolean
	local radius = Bounds.extent(box)
	local lo, hi = box.frame.Position - radius, box.frame.Position + radius
	for x = math.floor(lo.X / CELL), math.floor(hi.X / CELL) do
		local row = index[x]
		if not row then
			continue
		end
		for z = math.floor(lo.Z / CELL), math.floor(hi.Z / CELL) do
			local cell = row[z]
			if not cell then
				continue
			end
			for _, entry in cell do
				if
					lo.X < entry.hi.X
					and hi.X > entry.lo.X
					and lo.Y < entry.hi.Y
					and hi.Y > entry.lo.Y
					and lo.Z < entry.hi.Z
					and hi.Z > entry.lo.Z
					and Bounds.overlaps(box, entry.box)
				then
					return true
				end
			end
		end
	end
	return false
end

function Placement.groundFrame(frame: CFrame, heightAt: Height, radius: number?): CFrame?
	local origin = frame.Position
	local y = heightAt(origin)
	if y == nil then
		return nil
	end
	local right = V(frame.RightVector.X, 0, frame.RightVector.Z).Unit
	local back = V(-frame.LookVector.X, 0, -frame.LookVector.Z).Unit
	local stride = radius or 2.4
	local function along(direction: Vector3): Vector3
		local low = heightAt(origin - direction * stride) or y
		local high = heightAt(origin + direction * stride) or y
		return (direction + Vector3.yAxis * ((high - low) / (2 * stride))).Unit
	end
	local x, z = along(right), along(back)
	local normal = z:Cross(x).Unit
	return CFrame.fromMatrix(V(origin.X, y, origin.Z), x, normal, x:Cross(normal))
end

function Placement.fitRatio(box: Box, frame: CFrame, size: Vector3): number
	local localBox = { frame = frame:ToObjectSpace(box.frame), size = box.size }
	local outer = localBox.frame.Position:Abs() + Bounds.extent(localBox)
	return math.min(
		(size.X / 2 + 0.05) / outer.X,
		(size.Z / 2 + 0.05) / outer.Z,
		if size.Y > 0 then (size.Y + 0.05) / outer.Y else math.huge
	)
end

function Placement.supported(box: Box, frame: CFrame, heightAt: Height, warp: number): boolean
	local localBox = { frame = frame:ToObjectSpace(box.frame), size = box.size }
	local radius = Bounds.extent(localBox)
	for x = -1, 1 do
		for z = -1, 1 do
			local point = frame:PointToWorldSpace(
				V(localBox.frame.X + x * radius.X, 0, localBox.frame.Z + z * radius.Z)
			)
			local y = heightAt(point)
			if y == nil or math.abs(point.Y - y) > warp then
				return false
			end
		end
	end
	return true
end

function Placement.footingsSupported(model: Model, heightAt: Height): boolean
	for _, child in model:GetDescendants() do
		if not child:IsA("BasePart") or child:GetAttribute("DecorFooting") ~= true then
			continue
		end
		local frame, size = child.CFrame, child.Size
		local cylinder = child:IsA("Part") and child.Shape == Enum.PartType.Cylinder
		local up = if cylinder then frame.RightVector else frame.UpVector
		local width = (if cylinder then frame.UpVector * size.Y else frame.RightVector * size.X)
			* 0.32
		local depth = frame.LookVector * (size.Z * 0.32)
		local height = if cylinder then size.X else size.Y
		if up.Y < 0 then
			up = -up
		end
		local sole = frame.Position - up * (height / 2)
		for _, offset in { Vector3.zero, width, -width, depth, -depth } do
			local point = sole + offset
			local ground = heightAt(point)
			if
				ground == nil
				or ground < point.Y - 0.16
				or ground > point.Y + up.Y * height - 0.07
			then
				return false
			end
		end
	end
	return true
end

function Placement.landmarkHeight(box: Box, ground: Vector3): boolean
	return box.frame.Y + Bounds.extent(box).Y - ground.Y >= 19
end

return Placement
