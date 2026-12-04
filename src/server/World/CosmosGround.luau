--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)
local Visuals = require(script.Parent.PropVisuals)

local Ground = {}

export type Island = {
	geometry: Model,
	frame: CFrame,
	accent: Color3,
	stone: Color3,
	material: Enum.Material,
	radius: number,
}

function Ground.ball(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	material: Enum.Material,
	color: Color3
): Part
	local part = Build.part(parent, name, size, frame, material, color)
	part.Shape = Enum.PartType.Ball
	return part
end

function Ground.at(island: Island, x: number, y: number, z: number): Vector3
	return island.frame:PointToWorldSpace(Vector3.new(x, y, z))
end

function Ground.surface(island: Island, x: number, z: number): Vector3
	local point = Ground.at(island, x, 0, z)
	local y = Layout.heightAt(point) or point.Y
	return Vector3.new(point.X, y, point.Z)
end

function Ground.field(
	ctx: Build.Context,
	island: Island,
	name: string,
	center: Vector3,
	size: Vector2
)
	local anchor = Build.anchor(
		ctx.fields,
		name,
		Vector3.new(size.X, 1, size.Y),
		CFrame.new(center - Vector3.yAxis * 0.5) * island.frame.Rotation
	)
	anchor:SetAttribute("FieldId", name)
end

function Ground.activityRing(island: Island, name: string, center: Vector3, radius: number)
	Build.ring(
		island.geometry,
		name,
		center + Vector3.yAxis * 0.08,
		radius,
		14,
		0.42,
		0.13,
		Enum.Material.Neon,
		island.accent
	)
end

function Ground.crystal(
	island: Island,
	position: Vector3,
	height: number,
	width: number,
	pose: CFrame
)
	Props.shard(
		island.geometry,
		position,
		height,
		width,
		pose,
		Enum.Material.Glacier,
		island.stone:Lerp(island.accent, 0.52)
	)
	Props.shard(
		island.geometry,
		position + pose.RightVector * (width * 0.38),
		height * 0.71,
		width * 0.23,
		pose * CFrame.Angles(0.04, 0, -0.12),
		Enum.Material.Neon,
		island.accent
	)
end

function Ground.pad(
	ctx: Build.Context,
	island: Island,
	name: string,
	center: Vector3,
	radius: number,
	color: Color3
): Part
	local top = center + Vector3.yAxis * 0.2
	local collider = Build.disc(
		island.geometry,
		name .. " Plinth",
		center + Vector3.yAxis * 0.09,
		radius + 1.25,
		0.22,
		Enum.Material.Metal,
		island.stone,
		true
	)
	local padFrame = CFrame.new(top) * island.frame.Rotation
	local baseScale = (radius + 1.25) / 10
	Visuals.walkSurface(collider, "activity_pad", padFrame, Vector3.new(baseScale, 1, baseScale))
	local ringScale = (radius + 0.32) / 8.95
	Visuals.place(island.geometry, "activity_pad_inlay", padFrame, {
		name = name .. " Rim",
		scale = Vector3.new(ringScale, 1, ringScale),
		color = color,
		material = Enum.Material.Neon,
		fallbackShape = "None",
	})
	local anchor = Build.pad(ctx, name, top - Vector3.yAxis * 0.1, radius)
	local lens = radius * 0.8
	Visuals.place(anchor, "pad_lens", padFrame + Vector3.yAxis * 0.02, {
		name = "Inset",
		scale = Vector3.new(lens, 1.4, lens),
		color = color,
		material = Enum.Material.Neon,
		transparency = 0.68,
		fallbackShape = "None",
	})
	return anchor
end

return Ground
