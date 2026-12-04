--!strict

local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local Placement = require(Mesh.BakedPlacement)

local PropVisuals = {}
PropVisuals.fallback = Placement.fallback

function PropVisuals.place(
	parent: Instance,
	key: string,
	frame: CFrame,
	props: Placement.Props?
): Part
	local options: Placement.Props = if props then table.clone(props) else {}
	options.parent = parent
	options.cframe = frame
	options.name = options.name or key:gsub("_", " ")
	return assert(Placement.place("props12/" .. key, options), "Missing prop bake: " .. key)
end

return PropVisuals
