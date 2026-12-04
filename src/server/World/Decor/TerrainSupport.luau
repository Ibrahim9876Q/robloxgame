--!strict

local Workspace = game:GetService("Workspace")

local Placement = require(script.Parent.Placement)

local TerrainSupport = {}
local probeAbove = Vector3.yAxis * 28
local probeDown = -Vector3.yAxis * 64

function TerrainSupport.resolve(
	world: Instance,
	heightAt: Placement.Height,
	provided: Placement.Height?
): (Placement.Height, string)
	if provided then
		return provided, "LayoutSurface"
	end
	local terrain = Workspace.Terrain
	if world:GetAttribute("TerrainReady") ~= true or typeof(terrain) ~= "Instance" then
		return heightAt, "LayoutHeight"
	end
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Include
	filter.FilterDescendantsInstances = { terrain }
	filter.IgnoreWater = true
	local function surfaceAt(point: Vector3): number?
		local nominal = heightAt(point)
		if nominal == nil then
			return nil
		end
		local origin = Vector3.new(point.X, nominal, point.Z) + probeAbove
		-- Limit the probe to the requested floor and preserve holes at shores and lift wells.
		local hit = Workspace:Raycast(origin, probeDown, filter)
		return if hit then hit.Position.Y else nil
	end
	return surfaceAt, "TerrainRaycast"
end

return TerrainSupport
