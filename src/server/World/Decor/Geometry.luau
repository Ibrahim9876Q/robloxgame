--!strict

local Geometry = {}

function Geometry.footing(part: BasePart)
	part:SetAttribute("DecorFooting", true)
end

function Geometry.part(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	material: Enum.Material,
	color: Color3,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, frame
	part.Shape = shape or Enum.PartType.Block
	part.Material, part.Color = material, color
	part.Anchored, part.CastShadow = true, false
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Parent = parent
	return part
end

function Geometry.partAt(
	parent: Instance,
	frame: CFrame,
	name: string,
	size: Vector3,
	position: Vector3,
	material: Enum.Material,
	color: Color3,
	rotation: CFrame?,
	shape: Enum.PartType?
): Part
	return Geometry.part(
		parent,
		name,
		size,
		frame * CFrame.new(position) * (rotation or CFrame.identity),
		material,
		color,
		shape
	)
end

function Geometry.foundationAt(
	parent: Instance,
	frame: CFrame,
	name: string,
	size: Vector3,
	position: Vector3,
	material: Enum.Material,
	color: Color3,
	rotation: CFrame?,
	shape: Enum.PartType?
): Part
	local axis = if shape == Enum.PartType.Cylinder then Vector3.xAxis else Vector3.yAxis
	local extended = axis * 0.56
	local pose = frame
		* CFrame.new(position)
		* (rotation or CFrame.identity)
		* CFrame.new(-extended / 2)
	local footing = Geometry.part(parent, name, size + extended, pose, material, color, shape)
	Geometry.footing(footing)
	return footing
end

function Geometry.stroke(
	parent: Instance,
	name: string,
	from: Vector3,
	to: Vector3,
	width: number,
	depth: number,
	material: Enum.Material,
	color: Color3,
	cylinder: boolean?
): Part
	local delta = to - from
	local up = if math.abs(delta.Y) > delta.Magnitude * 0.98 then Vector3.xAxis else Vector3.yAxis
	local frame = CFrame.lookAt(from:Lerp(to, 0.5), to, up)
	if cylinder then
		return Geometry.part(
			parent,
			name,
			Vector3.new(delta.Magnitude, width, depth),
			frame * CFrame.Angles(0, math.pi / 2, 0),
			material,
			color,
			Enum.PartType.Cylinder
		)
	end
	return Geometry.part(
		parent,
		name,
		Vector3.new(width, depth, delta.Magnitude),
		frame,
		material,
		color
	)
end

function Geometry.model(name: string, frame: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = frame
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

-- Stable across rebuilds, with fractional world positions preserved in the seed.
function Geometry.seed(point: Vector3): number
	return (
		math.round(point.X * 97) * 2971
		+ math.round(point.Z * 89) * 1973
		+ math.round(point.Y * 101) * 911
	)
			% 2147483646
		+ 1
end

return Geometry
