--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)

export type Context = {
	geometry: Folder,
	fields: Model,
	boards: Folder,
	pads: Model,
	gates: Folder,
	zones: Model,
}

local Build = {}

Build.black = Color3.fromRGB(19, 20, 25)
Build.charcoal = Color3.fromRGB(33, 34, 40)
Build.slate = Color3.fromRGB(48, 49, 55)
Build.ash = Color3.fromRGB(82, 83, 90)
Build.bone = Color3.fromRGB(208, 210, 215)
Build.white = Color3.fromRGB(240, 243, 250)

local definitions: { [Types.ZoneId]: Types.ZoneDef } = {}
for _, definition in Config.Zones do
	definitions[definition.id] = definition
end

function Build.zone(id: Types.ZoneId): Types.ZoneDef
	return definitions[id]
end

function Build.folder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function Build.model(parent: Instance, name: string, streamingMode: Enum.ModelStreamingMode): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = streamingMode
	model.Parent = parent
	return model
end

local function finish(
	part: BasePart,
	name: string,
	size: Vector3,
	frame: CFrame,
	material: Enum.Material,
	color: Color3,
	solid: boolean?
)
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Material = material
	part.Color = color
	part.Anchored = true
	part.CanCollide = solid == true
	part.CanQuery = solid == true
	part.CanTouch = false
	part.CastShadow = solid == true
end

function Build.part(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	material: Enum.Material,
	color: Color3,
	solid: boolean?
): Part
	local part = Instance.new("Part")
	finish(part, name, size, frame, material, color, solid)
	part.Parent = parent
	return part
end

function Build.wedge(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	material: Enum.Material,
	color: Color3,
	solid: boolean?
): WedgePart
	local wedge = Instance.new("WedgePart")
	finish(wedge, name, size, frame, material, color, solid)
	wedge.Parent = parent
	return wedge
end

function Build.anchor(parent: Instance, name: string, size: Vector3, frame: CFrame): Part
	local part = Build.part(parent, name, size, frame, Enum.Material.SmoothPlastic, Build.black)
	part.Transparency = 1
	return part
end

function Build.disc(
	parent: Instance,
	name: string,
	center: Vector3,
	radius: number,
	height: number,
	material: Enum.Material,
	color: Color3,
	solid: boolean?
): Part
	local part = Build.part(
		parent,
		name,
		Vector3.new(height, radius * 2, radius * 2),
		CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2),
		material,
		color,
		solid
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

function Build.stroke(
	parent: Instance,
	name: string,
	from: Vector3,
	to: Vector3,
	width: number,
	height: number,
	material: Enum.Material,
	color: Color3
): Part
	local delta = to - from
	local up = if math.abs(delta.Y) > delta.Magnitude * 0.98 then Vector3.xAxis else Vector3.yAxis
	return Build.part(
		parent,
		name,
		Vector3.new(width, height, delta.Magnitude),
		CFrame.lookAt(from:Lerp(to, 0.5), to, up),
		material,
		color
	)
end

function Build.ring(
	parent: Instance,
	name: string,
	center: Vector3,
	radius: number,
	sides: number,
	width: number,
	height: number,
	material: Enum.Material,
	color: Color3,
	phase: number?
)
	local offset = phase or 0
	for index = 0, sides - 1 do
		local angle = index * 2 * math.pi / sides + offset
		local nextAngle = angle + 2 * math.pi / sides
		local from = center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		local to = center
			+ Vector3.new(math.cos(nextAngle) * radius, 0, math.sin(nextAngle) * radius)
		Build.stroke(parent, name, from, to, width, height, material, color)
	end
end

function Build.sign(
	parent: Instance,
	name: string,
	frame: CFrame,
	width: number,
	height: number,
	title: string,
	accent: Color3
)
	local panel = Build.part(
		parent,
		name,
		Vector3.new(width, height, 0.55),
		frame,
		Enum.Material.Slate,
		Build.black
	)
	Build.part(
		parent,
		"Sign Inlay",
		Vector3.new(width - 0.8, 0.13, 0.12),
		frame * CFrame.new(0, -height / 2 + 0.28, -0.32),
		Enum.Material.Neon,
		accent
	)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Lettering"
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(750, 156)
	surface.LightInfluence = 0
	surface.MaxDistance = 130
	surface.Parent = panel

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.46)
	label.Size = UDim2.fromScale(0.94, 0.72)
	label.BackgroundTransparency = 1
	label.Text = string.upper(title)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Build.white
	label.TextStrokeColor3 = Build.black
	label.TextStrokeTransparency = 0.55
	label.Parent = surface
end

function Build.board(ctx: Context, name: string, base: Vector3, target: Vector3, accent: Color3)
	local boardCenter = base + Vector3.new(0, 5.7, 0)
	local frame = CFrame.lookAt(boardCenter, Vector3.new(target.X, boardCenter.Y, target.Z))
	local panel =
		Build.part(ctx.boards, name, Vector3.new(14, 9, 1), frame, Enum.Material.Slate, Build.black)
	for _, x in { -7.35, 7.35 } do
		Build.part(
			panel,
			"Stone Mullion",
			Vector3.new(0.75, 9.7, 1.5),
			frame * CFrame.new(x, 0, 0.05),
			Enum.Material.Basalt,
			Build.slate
		)
		Build.part(
			panel,
			"Inlaid Silver",
			Vector3.new(0.12, 8.95, 0.12),
			frame * CFrame.new(x, 0, -0.74),
			Enum.Material.Neon,
			accent
		)
	end
	for _, y in { -4.78, 4.78 } do
		Build.part(
			panel,
			"Stone Rail",
			Vector3.new(15.6, 0.6, 1.6),
			frame * CFrame.new(0, y, 0),
			Enum.Material.Slate,
			Build.slate
		)
	end
	Build.part(
		panel,
		"Plinth",
		Vector3.new(16.5, 1.2, 3.6),
		frame * CFrame.new(0, -5.15, 0.25),
		Enum.Material.Basalt,
		Build.charcoal
	)
	Build.part(
		panel,
		"Crown",
		Vector3.new(1.2, 1.2, 1),
		frame * CFrame.new(0, 5.15, -0.18) * CFrame.Angles(0, 0, math.pi / 4),
		Enum.Material.Neon,
		accent
	)
end

function Build.region(ctx: Context, id: Types.ZoneId, center: Vector3, size: Vector3)
	Build.anchor(ctx.zones, id, size, CFrame.new(center))
end

function Build.pad(ctx: Context, name: string, center: Vector3, radius: number): Part
	local pad =
		Build.disc(ctx.pads, name, center, radius, 0.2, Enum.Material.SmoothPlastic, Build.black)
	pad.Transparency = 1
	return pad
end

return Build
