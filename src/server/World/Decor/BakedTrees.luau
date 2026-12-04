--!strict

local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local BakedPlacement = require(Mesh.BakedPlacement)
local ServerMesh = script.Parent.Parent.Parent.Mesh
local Catalog = require(ServerMesh.TreeCatalog)
local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local BakedTrees = {}
local V = Vector3.new

function BakedTrees.light(
	parent: Instance,
	name: string,
	frame: CFrame,
	size: number | Vector3,
	color: Color3
): BasePart
	local mesh = BakedPlacement.place("trees/pendant", {
		name = name,
		parent = parent,
		cframe = frame,
		scale = size,
		material = Enum.Material.Neon,
		color = color,
	})
	if mesh then
		return mesh
	end
	local scale = if typeof(size) == "Vector3" then size else Vector3.one * size
	return Geometry.part(
		parent,
		name,
		V(0.68, 0.83, 0.68) * scale,
		frame,
		Enum.Material.Neon,
		color,
		Enum.PartType.Ball
	)
end

function BakedTrees.make(
	model: Model,
	frame: CFrame,
	theme: Themes.Theme,
	scale: number,
	variant: number,
	hero: boolean,
	sapling: boolean
): BasePart?
	local heroMesh = if hero then Catalog.hero[theme.name] else nil
	local tinted = not heroMesh and variant ~= 2
	local data = heroMesh
		or (
			if tinted
				then Catalog.shared[theme.canopy][if variant == 1 then 1 else 2]
				else Catalog.district[theme.name]
		)
	local size = V(if hero then 1.05 else 1, if hero then 1.14 else 1, if hero then 1.05 else 1)
		* scale
	local bodyOptions: BakedPlacement.Props = {
		name = "Branching Crown and Roots",
		parent = model,
		cframe = frame,
		scale = size,
		color = if tinted then theme.leaf:Lerp(theme.tip, 0.59) else nil,
		fallbackColor = theme.leaf,
		castShadow = not sapling,
	}
	local body = BakedPlacement.place(data.key, bodyOptions)
	if not body then
		return nil
	end
	local sockets = data.sockets
	for i = 1, #sockets, 3 do
		local position = V(sockets[i], sockets[i + 1], sockets[i + 2]) * size
		local color = theme.glow:Lerp(theme.tip, if i % 2 == 0 then 0.23 else 0)
		BakedTrees.light(
			model,
			"Pendant Lantern",
			frame * CFrame.new(position),
			scale * (if heroMesh then 1.19 else 1),
			color
		)
	end
	local trunk = Geometry.part(
		model,
		"Rooted Trunk",
		V(1.46, 4.82, 1.40) * size,
		frame * CFrame.new(0, 2.11 * size.Y, 0),
		Enum.Material.SmoothPlastic,
		theme.bark
	)
	trunk.Transparency = 1
	trunk.CanCollide, trunk.CanQuery = true, true
	Geometry.footing(trunk)
	model:SetAttribute("BlenderTree", true)
	model:SetAttribute("TreeVariant", if heroMesh then 4 else variant)
	return trunk
end

return BakedTrees
