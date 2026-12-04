--!strict

local CollectionService = game:GetService("CollectionService")
local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local BakedPlacement = require(Mesh.BakedPlacement)
local BakedTrees = require(script.Parent.BakedTrees)
local Geometry = require(script.Parent.Geometry)
local Themes = require(script.Parent.Themes)

local BakedProps = {}
local V = Vector3.new
local parchment = Color3.fromRGB(255, 246, 241)
local front = CFrame.Angles(0, math.pi, 0)
type Prop = { body: string, name: string }
local function design(body: string, name: string): Prop
	return { body = body, name = name }
end

local props: { [string]: Prop } = {
	lantern = design("lantern_post", "Caged Lantern Post"),
	bench = design("bench", "Carved Bench"),
	crag = design("crag", "Crystal Outcrop"),
	ruin = design("ruin", "Broken Archway"),
	banner = design("banner_pole", "Banner Mast"),
	statue = design("guardian", "Stone Guardian"),
	monument = design("guardian", "Guardian Monument"),
	hero_statue = design("guardian", "District Sentinel"),
}

local function collider(model: Model, pose: CFrame, center: Vector3, size: Vector3)
	local part = Geometry.part(
		model,
		"Decor Collider",
		size,
		pose * CFrame.new(center),
		Enum.Material.Slate,
		parchment
	)
	part.Transparency = 1
	part.CanCollide, part.CanQuery = true, true
end

local function footing(
	model: Model,
	frame: CFrame,
	x: number,
	width: number,
	height: number,
	scale: Vector3
)
	local part = Geometry.part(
		model,
		"Foundation Anchor",
		V(width, height, width) * scale,
		frame * CFrame.new(V(x, height * 0.5 - 0.27 / scale.Y, 0) * scale),
		Enum.Material.SmoothPlastic,
		parchment
	)
	part.Transparency = 1
	Geometry.footing(part)
end

function BakedProps.build(kind: string, model: Model, frame: CFrame, theme: Themes.Theme): boolean
	local cosmic = theme.canopy == "crystal" or theme.canopy == "spire"
	local prop = props[kind]
		or (
			if kind == "gate"
				then {
					body = if cosmic then "arch_gate" else "torii",
					name = if cosmic then "Stone Arch" else "Swept Torii",
				}
				else nil
		)
	if not prop then
		return false
	end
	local size = if kind == "hero_statue"
		then V(2.20, 2.62, 2.20)
		elseif kind == "monument" then V(1.64, 1.42, 1.50)
		else Vector3.one
	local tint = if kind == "gate" and not cosmic
		then theme.paint:Lerp(parchment, 0.34)
		elseif kind == "crag" then theme.tip:Lerp(parchment, 0.31)
		else theme.stone:Lerp(parchment, 0.58)
	local pose = frame * front
	local bodyOptions: BakedPlacement.Props = {
		name = prop.name,
		parent = model,
		cframe = pose,
		scale = size,
		color = tint,
		castShadow = kind ~= "bench",
	}
	local body = BakedPlacement.place("propkit/" .. prop.body, bodyOptions)
	if not body then
		return false
	end
	local function light(name: string, at: Vector3, dimensions: Vector3, color: Color3): BasePart
		return BakedTrees.light(model, name, pose * CFrame.new(at * size), dimensions * size, color)
	end
	if kind == "banner" then
		local clothOptions: BakedPlacement.Props = {
			name = "Festival Standard",
			parent = model,
			cframe = pose * CFrame.new(0.70, 7.11, 0),
			color = theme.paint:Lerp(theme.tip, 0.41),
			material = Enum.Material.Fabric,
			doubleSided = true,
		}
		local standard = BakedPlacement.place("propkit/banner_cloth", clothOptions)
		if not standard then
			model:ClearAllChildren()
			return false
		end
		CollectionService:AddTag(standard, "DecorBanner")
		footing(model, pose, -0.99, 0.78, 0.53, size)
	elseif kind == "gate" then
		for _, side in { -1, 1 } do
			footing(model, pose, side * 7.14, 0.90, 0.56, size)
			collider(model, pose, V(side * 7.02, 4.43, 0), V(1.10, 8.52, 1.45))
			light("Keystone Jewel", V(0, 9.43, side * 0.30), V(0.75, 0.94, 0.36), theme.glow)
		end
	elseif kind == "ruin" or kind == "bench" then
		local reach = if kind == "ruin" then 5.13 else 1.73
		for _, side in { -1, 1 } do
			footing(model, pose, side * reach, 0.65, 0.57, size)
		end
	elseif kind == "lantern" then
		footing(model, pose, 0, 0.86, 0.57, size)
		local lamp = light("Lantern Glass", V(0, 4.77, 0), V(1.77, 1.45, 1.77), theme.glow)
		CollectionService:AddTag(lamp, "FxLantern")
	elseif kind == "crag" then
		collider(model, pose, V(0, 1.37, 0), V(7.6, 2.74, 4.0))
		for _, at in { V(0.55, 7.53, -0.1), V(-3.42, 5.84, 0.1), V(4.30, 6.25, 0.92) } do
			light("Crystal Glimmer", at, V(0.78, 1.66, 0.78), theme.glow)
		end
	else
		footing(model, pose, 0, 1.56, 0.77, size)
		collider(model, pose, V(0, 1.58, 0) * size, V(2.64, 3.16, 1.88) * size)
		light("Guardian Heart", V(0, 4.94, 0.82), V(0.88, 0.92, 0.42), theme.glow)
	end
	model:SetAttribute("BlenderProp", true)
	return true
end

return BakedProps
