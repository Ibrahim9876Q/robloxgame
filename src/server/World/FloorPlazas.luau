--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local ModelKit = require(script.Parent.ModelKit)
local PlazaFinish = require(script.Parent.PlazaFinish)

local FloorPlazas = {}
type Floor = Layout.Floor
FloorPlazas.levels = Layout.floors

local function floorDirectory(ctx: Build.Context, floor: Floor, index: number)
	local panel = Build.placeBoard(ctx.infoBoards, "floor" .. index, floor.color)
	local directory = Instance.new("SurfaceGui")
	directory.Name = "Directory"
	directory.Face = Enum.NormalId.Front
	directory.CanvasSize = Vector2.new(1000, 600)
	directory.LightInfluence = 0
	directory.Brightness = 1.2
	directory.MaxDistance = 300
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
		panel,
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
	floorDirectory(ctx, floor, index)
	if index == 1 then
		return
	end
	local court = Build.model(geometry, "Arrival Court", Enum.ModelStreamingMode.Persistent)
	local center = floor.center + Vector3.new(-17, 0, 0)
	PlazaFinish.promenade(court, floor.center, floor.color, index)
	Build.ring(
		court,
		"Cardinal Inlay",
		center + Vector3.yAxis * 0.28,
		11.4,
		8,
		0.25,
		0.07,
		Enum.Material.Neon,
		floor.color,
		math.pi / 8
	)
	for direction = 0, 7 do
		local angle = direction * math.pi / 4
		local axis = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local origin = center + Vector3.yAxis * 0.26
		Build.stroke(
			court,
			"Stone Compass",
			origin + axis * 2.1,
			origin + axis * 10.45,
			0.32,
			0.07,
			Enum.Material.Granite,
			floor.stone:Lerp(Build.black, 0.32)
		)
	end
end
local function terminal(
	geometry: Instance,
	base: Vector3,
	toward: Vector3,
	color: Color3,
	text: string,
	lift: number
): Vector3
	local terminalModel = Build.model(geometry, "Lift Terminal", Enum.ModelStreamingMode.Persistent)
	terminalModel:SetAttribute("MapLift", lift)
	geometry = terminalModel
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

	-- The mainland has an actual shaft cutout. Only the inward edge is open to
	-- players, and the lift starts just before their feet leave the stone.
	for _, side in { -1, 1 } do
		Build.part(
			geometry,
			"Shaft Guard",
			Vector3.new(0.65, 3.1, 15.9),
			front * CFrame.new(side * 7.6, 1.45, 0.06),
			Enum.Material.Basalt,
			Build.slate,
			true
		)
		Build.part(
			geometry,
			"Shaft Guard Inlay",
			Vector3.new(0.7, 0.13, 15.5),
			front * CFrame.new(side * 7.6, 3.04, 0.06),
			Enum.Material.Neon,
			color
		)
	end
	Build.part(
		geometry,
		"Shaft Back Guard",
		Vector3.new(15.6, 3.1, 0.65),
		front * CFrame.new(0, 1.45, 7.6),
		Enum.Material.Basalt,
		Build.slate,
		true
	)
	local threshold = Build.part(
		geometry,
		"Lift Approach",
		Vector3.new(14, 1.35, 12),
		front * CFrame.new(0, -0.49, -13.5),
		Enum.Material.Brick,
		Color3.fromRGB(156, 116, 97),
		true
	)
	threshold:SetAttribute("MapWalkway", true)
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
	local site = Layout.liftSites[from]
	local base = Vector3.new(site.X, lower.center.Y, site.Y)
	local destination = Vector3.new(site.X, upper.center.Y, site.Y)
	local lowerInward = terminal(
		floorGeometry[from],
		base,
		Layout.liftInward[from],
		upper.color,
		"Floor " .. to .. " ↑",
		from
	)
	local upperInward = terminal(
		floorGeometry[to],
		destination,
		Layout.liftInward[from],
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
			CFrame.new(
				base:Lerp(destination, 0.5)
					+ Layout.liftInward[from]:Cross(Vector3.yAxis) * (side * 5.15)
			),
			Enum.Material.Neon,
			upper.color
		)
		rail.Transparency = 0.30
	end
end

return FloorPlazas
