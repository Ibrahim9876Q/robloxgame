--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local ModelKit = require(script.Parent.ModelKit)
local PlazaFinish = require(script.Parent.PlazaFinish)

local FloorPlazas = {}
local liftSites = { Vector2.new(124, 68), Vector2.new(14, -64) }

export type Floor = {
	center: Vector3,
	radius: number,
	color: Color3,
	stone: Color3,
	material: Enum.Material,
	name: string,
}

FloorPlazas.levels = {
	{
		center = Vector3.zero,
		radius = 119,
		color = Color3.fromRGB(160, 220, 255),
		stone = Color3.fromRGB(107, 112, 129),
		material = Enum.Material.Slate,
		name = "Pale Hollow",
	},
	{
		center = Vector3.new(40, 220, 30),
		radius = 65,
		color = Color3.fromRGB(255, 192, 97),
		stone = Color3.fromRGB(161, 145, 130),
		material = Enum.Material.Limestone,
		name = "Ascension Terrace",
	},
	{
		center = Vector3.new(78, 440, -10),
		radius = 63,
		color = Color3.fromRGB(150, 166, 255),
		stone = Color3.fromRGB(145, 155, 177),
		material = Enum.Material.Concrete,
		name = "Transcendence Crown",
	},
} :: { Floor }

local function floorDirectory(
	ctx: Build.Context,
	geometry: Instance,
	floor: Floor,
	index: number
): Part
	local center = floor.center
	local offset = if index == 1 then Vector3.new(77, 0, 49) else Vector3.new(0, 0, 31)
	local base = center + offset
	local target = if index == 1 then center + Vector3.new(37, 0, 44) else center
	local panel = Build.panel(ctx.infoBoards, "floor" .. index, base, target, floor.color, 23, 14)
	panel:SetAttribute("Floor", index)
	local directory = Instance.new("SurfaceGui")
	directory.Name = "Directory"
	directory.Face = Enum.NormalId.Front
	directory.CanvasSize = Vector2.new(1000, 600)
	directory.LightInfluence = 0
	directory.Brightness = 1.2
	directory.MaxDistance = 105
	directory.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = directory
	for _, zone in Build.zones do
		if zone.floor ~= index then
			continue
		end
		local row = Instance.new("TextLabel")
		row.LayoutOrder = zone.order
		row.Size = UDim2.fromScale(0.9, 0.144)
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.GothamMedium
		row.TextScaled = true
		row.RichText = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = Build.white
		local requirement = if zone.requirement.kind == "free"
			then "Open from arrival"
			else zone.requirement.label
		row.Text = string.format(
			'<font color="#%s"><b>%s</b></font>\n%s',
			zone.accent:ToHex(),
			zone.name,
			requirement
		)
		row.Parent = directory
	end
	local cap = panel.CFrame * CFrame.new(0, 9.4, 0)
	Build.sign(
		geometry,
		"Floor Sign",
		cap,
		29,
		3,
		string.format("Floor %d · %s", index, floor.name),
		floor.color
	)
	return panel
end

function FloorPlazas.build(ctx: Build.Context, geometry: Folder, index: number, floor: Floor)
	local center = floor.center
	local island: Ground.Island = {
		geometry = Build.model(geometry, "Arrival Plaza", Enum.ModelStreamingMode.Default),
		frame = CFrame.new(center),
		accent = floor.color,
		stone = floor.stone,
		material = floor.material,
		radius = floor.radius,
	}
	Ground.build(island, 9401 + index)
	local directory = floorDirectory(ctx, island.geometry, floor, index)
	if index == 1 then
		return
	end

	Build.disc(
		island.geometry,
		"Arrival Deck",
		center - Vector3.yAxis * 0.65,
		26,
		1.6,
		floor.material,
		floor.stone:Lerp(Build.bone, 0.21),
		true
	)
	Build.ring(
		island.geometry,
		"Observatory Dial",
		center + Vector3.yAxis * 0.17,
		24,
		16,
		0.48,
		0.08,
		Enum.Material.Neon,
		floor.color
	)
	Build.ring(
		island.geometry,
		"Inner Dial",
		center + Vector3.yAxis * 0.17,
		11.2,
		8,
		0.3,
		0.08,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 8
	)
	PlazaFinish.build(island, directory)
end

local function terminal(
	geometry: Instance,
	base: Vector3,
	floor: Floor,
	color: Color3,
	text: string,
	lift: number
): Vector3
	local terminalModel = Build.model(geometry, "Lift Terminal", Enum.ModelStreamingMode.Persistent)
	terminalModel:SetAttribute("MapLift", lift)
	geometry = terminalModel
	local toward = (floor.center - base).Unit
	local front = CFrame.lookAt(base, base + toward)
	local model = ModelKit.place("LiftFrame", front, nil, function(part)
		return part.Name ~= "Bevel"
	end)
	if model then
		ModelKit.tint(model, color, color:Lerp(Build.charcoal, 0.5))
		model.Parent = geometry
	else
		local axis = front * CFrame.new(0, 9, 0.7)
		for index = 0, 9 do
			local angle = index * math.pi / 5 + math.pi / 10
			local radial = Vector3.new(math.cos(angle), math.sin(angle), 0)
			local pose = axis * CFrame.new(radial * 7.5) * CFrame.Angles(0, 0, angle + math.pi / 2)
			Build.part(
				geometry,
				"Lift Ring Segment",
				Vector3.new(5.15, 1.8, 2.1),
				pose,
				Enum.Material.Basalt,
				Build.charcoal
			)
			Build.part(
				geometry,
				"Lift Inlay",
				Vector3.new(3.9, 0.49, 0.16),
				pose * CFrame.new(0, 0, -1.1),
				Enum.Material.Neon,
				color
			)
		end
	end

	-- The raised platform stops at the beam mouth, so the shaft is open on both floors.
	local mouth = base + toward * 6.2
	local plaza = floor.center - toward * (floor.radius - 5)
	local span = (plaza - mouth).Magnitude
	local walkway = CFrame.lookAt(mouth:Lerp(plaza, 0.5), plaza)
	local approach = Build.part(
		geometry,
		"Lift Approach",
		Vector3.new(15, 1.65, span),
		walkway * CFrame.new(0, -0.825, 0),
		Enum.Material.Basalt,
		Build.slate,
		true
	)
	approach:SetAttribute("MapWalkway", true)
	for _, side in { -1, 1 } do
		Build.part(
			geometry,
			"Lift Approach Inlay",
			Vector3.new(0.28, 0.12, span),
			walkway * CFrame.new(side * 6.85, 0.055, 0),
			Enum.Material.Neon,
			color
		)
	end
	Build.ring(
		geometry,
		"Lift Threshold",
		base + Vector3.yAxis * 0.15,
		7.2,
		12,
		0.55,
		0.1,
		Enum.Material.Neon,
		color
	)
	Build.sign(geometry, "Lift Destination", front * CFrame.new(0, 17, 0.3), 14, 2.4, text, color)
	return toward
end

local function stop(
	ctx: Build.Context,
	base: Vector3,
	destination: Vector3,
	from: number,
	to: number,
	sourceInward: Vector3,
	destinationInward: Vector3
)
	local height = Vector3.yAxis * 3.8
	local trigger = Build.anchor(
		ctx.lifts,
		string.format("Floor%dTo%d", from, to),
		Vector3.new(11, 8, 16),
		CFrame.lookAt(base + Vector3.yAxis * 4.15, base + Vector3.yAxis * 4.15 + sourceInward)
	)
	trigger:SetAttribute("From", from)
	trigger:SetAttribute("To", to)
	trigger:SetAttribute("Floor", from)
	trigger:SetAttribute("FromCFrame", CFrame.lookAt(base + height, base + height - sourceInward))
	-- Clear the paired trigger on arrival so a held movement input cannot loop between floors.
	local landing = destination + destinationInward * 14 + height
	trigger:SetAttribute("ToCFrame", CFrame.lookAt(landing, landing + destinationInward))
end

function FloorPlazas.lift(
	ctx: Build.Context,
	floorGeometry: { Folder },
	from: number,
	_previousX: number,
	_previousZ: number
)
	local to = from + 1
	local lower = FloorPlazas.levels[from]
	local upper = FloorPlazas.levels[to]
	local site = liftSites[from]
	local base = Vector3.new(site.X, lower.center.Y, site.Y)
	local destination = Vector3.new(site.X, upper.center.Y, site.Y)
	local lowerInward =
		terminal(floorGeometry[from], base, lower, upper.color, "Floor " .. to .. " ↑", from)
	local upperInward = terminal(
		floorGeometry[to],
		destination,
		upper,
		lower.color,
		"Floor " .. from .. " ↓",
		from
	)
	stop(ctx, base, destination, from, to, lowerInward, upperInward)
	stop(ctx, destination, base, to, from, upperInward, lowerInward)

	local shaftModel =
		Build.model(floorGeometry[from], "Lift Shaft", Enum.ModelStreamingMode.Persistent)
	shaftModel:SetAttribute("MapLift", from)
	local shaft = Build.disc(
		shaftModel,
		"Lift Column",
		base:Lerp(destination, 0.5),
		4.6,
		destination.Y - base.Y,
		Enum.Material.Neon,
		upper.color
	)
	shaft.Transparency = 0.89
	for _, side in { -1, 1 } do
		local rail = Build.part(
			shaftModel,
			"Lift Guide",
			Vector3.new(0.18, destination.Y - base.Y, 0.18),
			CFrame.new(base:Lerp(destination, 0.5) + Vector3.xAxis * (side * 5.15)),
			Enum.Material.Neon,
			upper.color
		)
		rail.Transparency = 0.30
	end
end

return FloorPlazas
