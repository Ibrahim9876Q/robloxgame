--!strict

local Placement = require(game:GetService("ReplicatedStorage").Shared.Mesh.BakedPlacement)

local SurfaceArt = {}

function SurfaceArt.mount(
	parent: Instance,
	key: string,
	top: CFrame,
	scale: Vector3?,
	color: Color3?,
	fallback: { BasePart }
)
	local group = string.format("%s@%.2f,%.2f,%.2f", key, top.X, top.Y, top.Z)
	local anchor = Placement.place("paths12/" .. key, {
		name = "Baked " .. key,
		parent = parent,
		cframe = top,
		scale = scale,
		color = color,
		material = Enum.Material.SmoothPlastic,
		fallbackShape = "None",
		fallbackGroup = group,
		allowOrigin = key == "pale_field",
	})
	if not anchor then
		return
	end

	for _, part in fallback do
		Placement.fallback(part, group)
	end
end

return SurfaceArt
