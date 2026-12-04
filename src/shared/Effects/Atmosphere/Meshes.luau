--!strict

local Shared = script.Parent.Parent.Parent
local BakedMesh = require(Shared.Mesh.BakedMesh)
local Data = Shared.Mesh.Data.atmosphere

type Design = {
	data: unknown,
	material: Enum.Material,
	transparency: number?,
	doubleSided: boolean?,
}
local neon = Enum.Material.Neon
local metal = Enum.Material.Metal
local plastic = Enum.Material.SmoothPlastic
local WHITE = Color3.new(1, 1, 1)

local function spec(
	data: unknown,
	material: Enum.Material,
	transparency: number?,
	doubleSided: boolean?
): Design
	return {
		data = data,
		material = material,
		transparency = transparency,
		doubleSided = doubleSided,
	}
end

local designs: { [string]: Design } = {
	crystal_shell = spec(require(Data.crystal_shell), plastic, 0.48, true),
	crystal_core = spec(require(Data.crystal_core), neon),
	ring = spec(require(Data.ring), neon),
	rune = spec(require(Data.rune), neon, 0.13),
	diamond = spec(require(Data.diamond), neon, 0.1),
	planet_globe = spec(require(Data.planet_globe), neon),
	planet_rings = spec(require(Data.planet_rings), neon, 0.25),
	lantern_frame = spec(require(Data.lantern_frame), metal),
	lantern_glow = spec(require(Data.lantern_glow), neon, 0.06),
	star = spec(require(Data.star), neon, 0.23),
	petal = spec(require(Data.petal), neon, 0.3, true),
	nebula_shell = spec(require(Data.nebula_shell), neon, nil, true),
	orbit_ribbon = spec(require(Data.orbit_ribbon), neon, 0.18, true),
	aurora_curtain = spec(require(Data.aurora_curtain), neon, nil, true),
}
local forms: { [string]: { string } } = {
	Crystal = { "crystal_shell", "crystal_core" },
	Diamond = { "diamond" },
	Lantern = { "lantern_frame", "lantern_glow" },
	Ring = { "ring" },
	Rune = { "rune" },
}

local Meshes = {}
local ready: { [string]: boolean } = {}
local prepared = false
local warmed = false

-- Cold templates yield through the shared queue. LOD callbacks only clone warmed data.
function Meshes.prepare(): boolean
	if prepared then
		return warmed
	end
	prepared = true
	if not BakedMesh.available() then
		return false
	end
	for key, design in designs do
		local clone = BakedMesh.part(design.data, { name = key, priority = "effects" })
		if clone then
			ready[key] = true
			warmed = true
			clone:Destroy()
		end
	end
	return warmed
end

function Meshes.part(
	key: string,
	parent: Instance,
	name: string,
	pose: CFrame,
	scale: number | Vector3,
	tint: Color3
): MeshPart?
	if not ready[key] then
		return nil
	end
	local design = designs[key]
	return BakedMesh.part(design.data, {
		name = name,
		priority = "effects",
		parent = parent,
		cframe = pose,
		scale = scale,
		color = tint,
		material = design.material,
		transparency = design.transparency,
		doubleSided = design.doubleSided,
		canCollide = false,
		canQuery = false,
		canTouch = false,
		castShadow = false,
	})
end

function Meshes.planet(
	parent: Instance,
	pose: CFrame,
	scale: number,
	primary: Color3,
	secondary: Color3
): (MeshPart?, MeshPart?)
	if not ready.planet_globe or not ready.planet_rings then
		return nil, nil
	end
	local body =
		Meshes.part("planet_globe", parent, "Banded Planet", pose, scale, primary:Lerp(WHITE, 0.49))
	if not body then
		return nil, nil
	end
	local rings = Meshes.part(
		"planet_rings",
		parent,
		"Planet Rings",
		pose,
		scale,
		secondary:Lerp(WHITE, 0.43)
	)
	if not rings then
		body:Destroy()
		return nil, nil
	end
	return body, rings
end

function Meshes.ornament(
	parent: Model,
	kind: string,
	pose: CFrame,
	primary: Color3,
	secondary: Color3
): boolean
	if kind == "Planet" then
		return Meshes.planet(parent, pose, 0.88, primary, secondary) ~= nil
	end
	local layers = forms[kind]
	if not layers then
		return false
	end
	for _, key in layers do
		if not ready[key] then
			return false
		end
	end
	local first = Meshes.part(layers[1], parent, kind, pose, 0.9, primary:Lerp(WHITE, 0.48))
	if not first then
		return false
	end
	if
		layers[2]
		and not Meshes.part(layers[2], parent, "Inner Glow", pose, 0.9, secondary:Lerp(WHITE, 0.36))
	then
		first:Destroy()
		return false
	end
	return true
end

return Meshes
