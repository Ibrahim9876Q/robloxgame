--!strict

local Layout = require(script.Parent.Parent.Layout)
local Data = require(script.Parent.MeshData)

local WalkSurface = {}
type Probe = (Vector3) -> number?
local COLLISION_ERROR = 1.4

function WalkSurface.check(height: Data.Height, physical: Probe, failures: { string })
	for floor, level in Layout.floors do
		local total, valid, contact = 0, 0, 0
		local minimum, maximum = math.huge, -math.huge
		local firstMismatch: string? = nil
		for _, reach in { 0, 0.25, 0.46, 0.63, 0.78, 0.86 } do
			for index = 0, if reach == 0 then 0 else 23 do
				local angle = index * math.pi / 12
				local point = level.center
					+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * (level.radius * reach)
				local authored = Layout.authoredHeightOnFloor(floor, point)
				if not authored or Layout.hole(floor, point, 4) then
					continue
				end
				total += 1
				local y = height(floor, point.X, point.Z)
				if y and math.abs(y - authored) < 18 then
					valid += 1
					minimum, maximum = math.min(minimum, y), math.max(maximum, y)
					local atSurface = Vector3.new(point.X, y, point.Z)
					local collision = physical(atSurface)
					if collision and math.abs(collision - y) <= COLLISION_ERROR then
						contact += 1
					elseif not firstMismatch then
						local hit = if collision then string.format("%.2f", collision) else "miss"
						firstMismatch = `expected {atSurface}, collision Y {hit}`
					end
				end
			end
		end
		if valid < total * 0.94 or maximum - minimum < 22 then
			table.insert(failures, `Floor {floor} polygon relief/coverage {valid}/{total}`)
		end
		if contact < valid * 0.95 then
			table.insert(
				failures,
				`Floor {floor} polygon collision agrees at {contact}/{valid} samples ({firstMismatch})`
			)
		end
		for index, site in Layout.liftSites do
			if floor ~= index and floor ~= index + 1 then
				continue
			end
			local edge = Layout.liftHalf - 0.7
			for _, dx in { -edge, -4, 0, 4, edge } do
				for _, dz in { -edge, -4, 0, 4, edge } do
					local point = Vector3.new(site.X + dx, level.center.Y, site.Y + dz)
					if height(floor, point.X, point.Z) or physical(point) then
						table.insert(
							failures,
							`Floor {floor} polygon blocks lift {index} at {point}`
						)
					end
				end
			end
		end
	end
end

return WalkSurface
