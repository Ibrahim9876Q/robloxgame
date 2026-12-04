--!strict

local Shared = game:GetService("ReplicatedStorage").Shared
local PrimitiveAudit = require(Shared.Mesh.PrimitiveAudit)

local PrimitiveWarnings = {}
local SCAN_INTERVAL = 3
local BATCH = 640

function PrimitiveWarnings.watch(world: Instance): () -> ()
	local warned: { [Instance]: boolean } = {}
	setmetatable(warned, { __mode = "k" })
	local descendants: { Instance } = {}
	local nextScan = 0
	local cursor = 1
	return function()
		if cursor > #descendants then
			if os.clock() < nextScan then
				return
			end
			descendants = world:GetDescendants()
			cursor = 1
		end
		local last = math.min(#descendants, cursor + BATCH - 1)
		for index = cursor, last do
			local instance = descendants[index]
			if not warned[instance] and instance:IsA("BasePart") then
				local area = PrimitiveAudit.area(world, instance, true)
				if area and instance:IsDescendantOf(world) then
					warned[instance] = true
					warn(
						string.format(
							"[PrimitiveAudit] %s at %s (%s, %.1f sq studs)",
							instance:GetFullName(),
							tostring(instance.Position),
							instance.ClassName,
							area
						)
					)
				end
			end
		end
		cursor = last + 1
		if cursor > #descendants then
			table.clear(descendants)
			nextScan = os.clock() + SCAN_INTERVAL
		end
	end
end

return PrimitiveWarnings
