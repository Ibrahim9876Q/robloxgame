--!strict

local Placement = require(game:GetService("ReplicatedStorage").Shared.Mesh.BakedPlacement)

local SurfaceArt = {}

function SurfaceArt.hide(part: BasePart)
	part.Transparency = 1
	part.CastShadow = false
	if part.CanCollide then
		part:SetAttribute("MapSurfaceCollider", true)
	end
end

function SurfaceArt.mount(
	parent: Instance,
	key: string,
	top: CFrame,
	scale: Vector3?,
	color: Color3?,
	surfaces: { BasePart }
): Part?
	for _, part in surfaces do
		SurfaceArt.hide(part)
	end
	local name = key:match("[^/]+$") or key
	local meshKey = if key:find("/", 1, true) then key else "paths12/" .. key
	return Placement.place(meshKey, {
		name = "Baked " .. name,
		parent = parent,
		cframe = top,
		scale = scale,
		color = color,
		material = Enum.Material.SmoothPlastic,
		fallbackShape = "None",
		floorWide = true,
		allowOrigin = name == "pale_field",
	})
end

return SurfaceArt
