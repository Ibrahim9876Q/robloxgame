--!strict

local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local Placement = require(Mesh.BakedPlacement)
local SurfaceArt = require(script.Parent.SurfaceArt)

local PropVisuals = {}

function PropVisuals.failureFallback(part: BasePart, group: string)
	SurfaceArt.hide(part)
	Placement.fallback(part, group, 0)
end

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

function PropVisuals.walkSurface(collider: BasePart, key: string, top: CFrame, scale: Vector3?)
	local group = string.format("%s@%.2f,%.2f,%.2f", key, top.X, top.Y, top.Z)
	PropVisuals.place(assert(collider.Parent, "Prop surface must be parented"), key, top, {
		name = "Baked " .. key,
		scale = scale,
		floorWide = true,
		fallbackGroup = group,
		fallbackShape = "None",
	})
	PropVisuals.failureFallback(collider, group)
end

return PropVisuals
