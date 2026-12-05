--!strict

local Bounds = require(script.Parent.MapBounds)

local MonumentClearance = {}
MonumentClearance.MODEL_NAME = "Essence Monument"
local MARGIN = 5

function MonumentClearance.reservation(world: Instance): Bounds.Box?
	local geometry = world:FindFirstChild("Geometry")
	local floor = if geometry then geometry:FindFirstChild("Floor1") else nil
	local monument = if floor then floor:FindFirstChild(MonumentClearance.MODEL_NAME) else nil
	if not monument then
		return nil
	end

	-- The baked anchors carry their Blender dimensions before client hydration.
	local bounds = Bounds.group(monument, CFrame.identity)
	bounds.size += Vector3.new(2, 0, 2) * MARGIN
	return bounds
end

return MonumentClearance
