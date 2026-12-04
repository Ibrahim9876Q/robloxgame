--!strict

local CollectionService = game:GetService("CollectionService")
local Bounds: { [string]: { number } } = require(script.Parent.WorldMeshBounds)

local Placement = {}
Placement.tag = "BakedMeshVisual"
Placement.fallbackTag = "BakedMeshFallback"

export type FallbackShape = "None" | "RingY" | "RingZ" | "CylinderY"

export type Props = {
	name: string?,
	parent: Instance?,
	cframe: CFrame?,
	scale: (number | Vector3)?,
	size: Vector3?,
	floor: number?,
	floorWide: boolean?,
	color: Color3?,
	fallbackColor: Color3?,
	fallbackShape: FallbackShape?,
	fallbackGroup: string?,
	allowOrigin: boolean?,
	material: Enum.Material?,
	transparency: number?,
	doubleSided: boolean?,
	castShadow: boolean?,
}

function Placement.place(key: string, props: Props?): Part?
	local bounds = Bounds[key]
	if not bounds then
		return nil
	end
	local options: Props = props or {}
	local requested = options.scale
	local scale = if typeof(requested) == "Vector3"
		then requested
		else Vector3.one * (requested or 1)
	local origin = options.cframe or CFrame.new(bounds[7], bounds[8], bounds[9])
	local offset = if options.size
		then CFrame.identity
		else CFrame.new(Vector3.new(bounds[1], bounds[2], bounds[3]) * scale)
	local part = Instance.new("Part")
	part.Name = options.name or "Baked Visual Anchor"
	part.Size = (options.size or Vector3.new(bounds[4], bounds[5], bounds[6]) * scale):Max(
		Vector3.one * 0.05
	)
	part.CFrame, part.PivotOffset = origin * offset, offset:Inverse()
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency, part.CastShadow = 1, false
	part.Color = options.color or Color3.new(1, 1, 1)
	part.Material = options.material
		or (if bounds[10] == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic)
	part:SetAttribute("BakedMesh", key)
	part:SetAttribute("BakedFallbackColor", options.fallbackColor)
	part:SetAttribute("BakedFallbackShape", options.fallbackShape)
	part:SetAttribute("BakedFallbackGroup", options.fallbackGroup)
	part:SetAttribute("BakedAllowOrigin", if options.allowOrigin then true else nil)
	part:SetAttribute("BakedFloorWide", if options.floorWide then true else nil)
	part:SetAttribute("BakedTransparency", options.transparency or 0)
	part:SetAttribute("BakedDoubleSided", options.doubleSided == true)
	part:SetAttribute("BakedCastShadow", options.castShadow == true)
	part:SetAttribute("Floor", options.floor)
	CollectionService:AddTag(part, Placement.tag)
	part.Parent = options.parent
	return part
end

function Placement.fallback(part: BasePart, group: string, visibleTransparency: number?)
	part:SetAttribute("BakedFallbackGroup", group)
	part:SetAttribute("BakedFallbackVisibleTransparency", visibleTransparency)
	CollectionService:AddTag(part, Placement.fallbackTag)
end

return Placement
