--!strict

local Mesh = script.Parent.Parent.Parent.Mesh
local BakedMesh = require(Mesh.BakedMesh)
local Data = Mesh.Data.atmosphere
local Fx = require(script.Parent.Parent.Primitives)

local globe = require(Data.backdrop_globe)
local bands = require(Data.backdrop_rings)
local nucleus = require(Data.backdrop_nucleus)

local BackdropMeshes = {}

function BackdropMeshes.planet(size: number, color: Color3, ice: Color3): (MeshPart?, MeshPart?)
	local body = BakedMesh.part(globe, {
		name = "Distant Ringed Planet",
		priority = "map",
		scale = size / 1.82,
		color = color:Lerp(Fx.white, 0.42),
		material = Enum.Material.Neon,
	})
	if not body then
		return nil, nil
	end
	local ring = BakedMesh.part(bands, {
		name = "Distant Planet Rings",
		priority = "map",
		scale = size / 1.82,
		color = ice:Lerp(Fx.white, 0.38),
		material = Enum.Material.Neon,
		transparency = 0.25,
		doubleSided = true,
	})
	if not ring then
		body:Destroy()
		return nil, nil
	end
	return body, ring
end

function BackdropMeshes.fallbackSphere(
	anchor: BasePart,
	size: number,
	color: Color3,
	alpha: number
): SphereHandleAdornment
	local sphere = Instance.new("SphereHandleAdornment")
	sphere.Name = "Fallback Glow"
	sphere.Adornee = anchor
	sphere.Radius = size / 2
	sphere.Color3 = color
	sphere.Transparency = alpha
	sphere.Parent = anchor
	return sphere
end

function BackdropMeshes.glow(
	anchor: BasePart,
	size: number,
	color: Color3,
	alpha: number
): (number) -> ()
	local opacity = alpha
	local mesh: MeshPart?
	local fallback: SphereHandleAdornment?
	task.defer(function()
		if not anchor.Parent then
			return
		end
		local result = BakedMesh.part(nucleus, {
			name = "Blender Sky Glow",
			priority = "effects",
			scale = size,
			color = color,
			material = Enum.Material.Neon,
		})
		if not anchor.Parent then
			if result then
				result:Destroy()
			end
		elseif result then
			mesh = result
			result:PivotTo(anchor.CFrame)
			result.Transparency = opacity
			result.Parent = anchor
			Fx.weld(result, anchor)
		else
			fallback = BackdropMeshes.fallbackSphere(anchor, size, color, opacity)
		end
	end)
	return function(value)
		opacity = value
		if mesh then
			mesh.Transparency = opacity
		elseif fallback then
			fallback.Transparency = opacity
		end
	end
end

return BackdropMeshes
