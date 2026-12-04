--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local Layout = require(script.Parent.Layout)

export type ZoneId = Types.ZoneId
export type Context = {
	geometry: Folder,
	fields: Model,
	boards: Folder,
	pads: Model,
	gates: Folder,
	zones: Model,
	infoBoards: Folder,
	runeAltars: Model,
	spawns: Model,
	lifts: Model,
}

local Build = {}

Build.black = Color3.fromRGB(30, 32, 41)
Build.charcoal = Color3.fromRGB(53, 56, 66)
Build.slate = Color3.fromRGB(76, 81, 94)
Build.ash = Color3.fromRGB(111, 117, 130)
Build.bone = Color3.fromRGB(208, 210, 215)
Build.white = Color3.fromRGB(240, 243, 250)

local definitions: { [Types.ZoneId]: Types.ZoneDef } = {}
Build.zones = Config.Zones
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

function Build.publishIslands(world: Folder)
	local parent = Build.folder(world, "Islands")
	for _, island in Layout.islands() do
		local marker = Build.folder(parent, island.id)
		marker:SetAttribute("Center", island.center)
		marker:SetAttribute("Radius", island.radius)
		marker:SetAttribute("Accent", island.accent)
		marker:SetAttribute("Accent2", island.accent2)
		marker:SetAttribute("Theme", island.theme)
		marker:SetAttribute("Floor", island.floor)
	end
end

function Build.decorate(world: Folder)
	local decorModule = script.Parent:FindFirstChild("Decor")
	if decorModule and decorModule:IsA("ModuleScript") then
		local decor = require(decorModule)
		decor.build(world, Layout)
	end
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
		local edge = to - from
		local inset = edge.Unit
			* math.min(edge.Magnitude * 0.1, width / 2 * math.tan(math.pi / sides) + 0.005)
		Build.stroke(parent, name, from + inset, to - inset, width, height, material, color)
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
	surface.MaxDistance = 300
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

function Build.pointLight(
	parent: BasePart,
	color: Color3,
	range: number,
	brightness: number
): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

function Build.placeBoard(
	parent: Instance,
	name: string,
	accent: Color3,
	instanceName: string?
): Part
	local site = assert(Layout.boardSites()[name], "Missing board slot " .. name)
	local frame = Layout.boardSlots()[name]
	local panel = Build.part(
		parent,
		instanceName or name,
		Vector3.new(site.width, site.height, 0.55),
		frame,
		Enum.Material.Slate,
		Build.black
	)
	panel:SetAttribute("Floor", site.floor)
	panel:SetAttribute("MapBoard", name)
	panel:SetAttribute("BoardAccent", accent)
	if site.relief > 0.38 then
		local depth = site.relief + 0.78
		Build.part(
			panel,
			"Board Retaining Foot",
			Vector3.new(site.width + 3, depth, 3.8),
			site.foot * CFrame.new(0, -depth / 2, 0),
			Enum.Material.Slate,
			Build.slate,
			true
		)
	end
	return panel
end

function Build.board(
	ctx: Context,
	name: string,
	_base: Vector3,
	_target: Vector3,
	accent: Color3
): Part
	return Build.placeBoard(ctx.boards, name, accent)
end

function Build.info(ctx: Context, name: string, accent: Color3): Part
	return Build.placeBoard(ctx.infoBoards, name, accent)
end
function Build.region(ctx: Context, id: Types.ZoneId, frame: CFrame, size: Vector3)
	local region = Build.anchor(ctx.zones, id, size, frame)
	region:SetAttribute("Floor", Build.zone(id).floor)
end

function Build.spawn(ctx: Context, id: Types.ZoneId, position: Vector3, target: Vector3)
	local floor = Build.zone(id).floor
	local height = assert(Layout.heightOnFloor(floor, position), id)
	local center = Vector3.new(position.X, height + 0.42, position.Z)
	local spawn = Build.anchor(
		ctx.spawns,
		id,
		Vector3.one,
		CFrame.lookAt(center, Vector3.new(target.X, center.Y, target.Z))
	)
	spawn:SetAttribute("Floor", Build.zone(id).floor)
end

function Build.pad(ctx: Context, name: string, center: Vector3, radius: number): Part
	local pad =
		Build.disc(ctx.pads, name, center, radius, 0.2, Enum.Material.SmoothPlastic, Build.black)
	pad.Transparency = 1
	return pad
end

return Build
