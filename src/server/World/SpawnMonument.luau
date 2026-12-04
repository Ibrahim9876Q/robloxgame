--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Masonry = require(script.Parent.Masonry)
local PaleHollow = require(script.Parent.PaleHollow)
local Props = require(script.Parent.Props)

local SpawnMonument = {}
local base = Layout.monument
local BASE = Vector3.new(base.X, (Layout.heightOnFloor(1, base) or 0) + 0.43, base.Z)
local ARRIVAL = PaleHollow.arrival
local FRAME = CFrame.lookAt(BASE, Vector3.new(ARRIVAL.X, BASE.Y, ARRIVAL.Z))
local ICE = Color3.fromRGB(173, 223, 255)
local SHADOW = Color3.fromRGB(94, 148, 208)
local SNOW = Color3.fromRGB(246, 250, 255)
local SIDES = 6
local THICKNESS = 0.1

local function nameplate(parent: Model)
	local panel = Build.part(
		parent,
		"Monument Nameplate",
		Vector3.new(18.8, 5.4, 0.66),
		FRAME * CFrame.new(0, 7.58, -1.06),
		Enum.Material.Slate,
		Build.black
	)

	local display = Instance.new("SurfaceGui")
	display.Name = "Monument Lettering"
	display.Face = Enum.NormalId.Front
	display.CanvasSize = Vector2.new(1280, 368)
	display.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	display.LightInfluence = 0
	display.Brightness = 1.75
	display.MaxDistance = 155
	display.Parent = panel

	local wordmark = Instance.new("TextLabel")
	wordmark.Name = "Game Name"
	wordmark.AnchorPoint = Vector2.new(0.5, 0.5)
	wordmark.Position = UDim2.fromScale(0.5, 0.5)
	wordmark.Size = UDim2.fromScale(0.93, 0.89)
	wordmark.BackgroundTransparency = 1
	wordmark.FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	wordmark.Text = "ESSENCE\nINCREMENTAL"
	wordmark.TextColor3 = Color3.new(1, 1, 1)
	wordmark.TextScaled = true
	wordmark.Parent = display

	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 150
	cap.Parent = wordmark

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(SNOW, ICE)
	gradient.Rotation = 90
	gradient.Parent = wordmark

	for _, side in { -1, 1 } do
		Build.part(
			parent,
			"Nameplate Stone Rail",
			Vector3.new(19.42, 0.39, 0.93),
			panel.CFrame * CFrame.new(0, side * 2.76, 0.08),
			Enum.Material.Basalt,
			Build.slate
		)
		Build.part(
			parent,
			"Nameplate Frost Inlay",
			Vector3.new(18.4, 0.083, 0.08),
			panel.CFrame * CFrame.new(0, side * 2.71, -0.43),
			Enum.Material.Neon,
			ICE
		)
		Build.part(
			parent,
			"Nameplate Keystone",
			Vector3.new(0.42, 0.42, 0.12),
			panel.CFrame * CFrame.new(side * 9.04, 0, -0.4) * CFrame.Angles(0, 0, math.pi / 4),
			Enum.Material.Neon,
			ICE
		)
	end
end

local function pedestal(parent: Folder)
	local monument = Build.model(parent, "Essence Monument", Enum.ModelStreamingMode.Atomic)
	Masonry.deck(
		monument,
		"Monument Plaza",
		BASE,
		12.6,
		12.3,
		1.4,
		Enum.Material.Slate,
		Build.charcoal
	)
	Build.disc(
		monument,
		"Monument Lower Step",
		BASE + Vector3.yAxis * 0.25,
		5.6,
		0.5,
		Enum.Material.Basalt,
		Build.slate,
		true
	)
	Build.disc(
		monument,
		"Monument Foot",
		BASE + Vector3.yAxis * 0.65,
		4.85,
		0.32,
		Enum.Material.Slate,
		Build.slate,
		true
	)
	Build.ring(
		monument,
		"White Foundation Ring",
		BASE + Vector3.yAxis * 0.83,
		4.7,
		18,
		0.39,
		0.13,
		Enum.Material.Neon,
		SNOW
	)
	Build.ring(
		monument,
		"Foundation Etching",
		BASE + Vector3.yAxis * 0.85,
		3.8,
		6,
		0.16,
		0.09,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 6
	)

	for _, side in { -1, 1 } do
		local pier = FRAME * CFrame.new(side * 3.42, 0.75, -0.1)
		Props.pier(monument, pier, 9.42, 1.6)
		Build.part(
			monument,
			"Pilaster Light",
			Vector3.new(0.14, 4.56, 0.14),
			pier * CFrame.new(side * 0.33, 2.71, -0.89),
			Enum.Material.Neon,
			ICE
		)
	end
	Build.part(
		monument,
		"Crown Lintel",
		Vector3.new(9.65, 0.73, 2.88),
		FRAME * CFrame.new(0, 9.96, 0.03),
		Enum.Material.Basalt,
		Build.slate
	)
	nameplate(monument)
end

local function facet(parent: Model, a: Vector3, b: Vector3, c: Vector3, tint: Color3)
	-- Split along the longest edge to form two right triangles.
	local ab = (b - a).Magnitude
	local ac = (c - a).Magnitude
	local bc = (c - b).Magnitude
	if ab > ac and ab > bc then
		a, c = c, a
	elseif ac > bc then
		a, b = b, a
	end

	local right = (c - a):Cross(b - a).Unit
	local back = (c - b).Unit
	local up = back:Cross(right)
	local height = math.abs((b - a):Dot(up))
	local widths = { math.abs((b - a):Dot(back)), math.abs((c - a):Dot(back)) }
	local first = CFrame.fromMatrix((a + b) / 2, right, up, back)
	local second = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	for index, frame in { first, second } do
		if widths[index] > 0.04 then
			local cut = Build.wedge(
				parent,
				"Cut Crystal Face",
				Vector3.new(THICKNESS, height, widths[index]),
				frame,
				Enum.Material.SmoothPlastic,
				tint
			)
			cut.Reflectance = 0.11
		end
	end
end

local function collar(center: Vector3, radius: number, level: number, lean: number): { Vector3 }
	local ring: { Vector3 } = table.create(SIDES)
	for index = 1, SIDES do
		local phase = (index - 1) * 2 * math.pi / SIDES + math.pi / 6
		ring[index] = center
			+ Vector3.new(math.cos(phase) * radius + lean, level, math.sin(phase) * radius * 0.87)
	end
	return ring
end

local function orbitMotes(parent: Model, center: Vector3)
	for index = 0, 3 do
		local phase = index * math.pi / 2
		local offset = Vector3.new(
			math.cos(phase) * 4.05,
			math.sin(phase + 0.6) * 1.69,
			math.sin(phase) * 3.88
		)
		local carrier = Build.anchor(
			parent,
			"Crown Mote Mount",
			Vector3.one * 0.24,
			CFrame.new(center + offset)
		)

		local motes = Instance.new("ParticleEmitter")
		motes.Name = "Crown Orbiting Motes"
		motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		motes.Color = ColorSequence.new(SNOW, ICE)
		motes.Rate = 1.65
		motes.Speed = NumberRange.new(0.28, 0.68)
		motes.SpreadAngle = Vector2.new(22, 22)
		motes.Lifetime = NumberRange.new(0.95, 1.8)
		motes.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.12),
			NumberSequenceKeypoint.new(0.35, 0.28),
			NumberSequenceKeypoint.new(1, 0.06),
		})
		motes.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.16),
			NumberSequenceKeypoint.new(0.72, 0.41),
			NumberSequenceKeypoint.new(1, 1),
		})
		motes.LightEmission = 0.8
		motes.LightInfluence = 0
		motes.LockedToPart = true
		motes:SetAttribute("AmbientRadius", 100)
		motes.Enabled = false
		motes.Parent = carrier
	end
end

local function crown(atmosphere: Model)
	local model = Build.model(atmosphere, "Essence Crown", Enum.ModelStreamingMode.Default)
	local center = BASE + Vector3.yAxis * 15.7
	local core = Build.anchor(model, "Essence Crown Pivot", Vector3.one, CFrame.new(center))
	model.PrimaryPart = core
	local light = Build.pointLight(core, ICE, 23, 1.35)
	light.Name = "Essence Crown Light"

	local lowerPoint = center + Vector3.new(-0.33, -4.15, 0)
	local tip = center + Vector3.new(0.88, 5.21, 0.38)
	local belly = collar(center, 3.16, -1, -0.15)
	local shoulder = collar(center, 1.69, 2.19, 0.19)
	for index = 1, SIDES do
		local nextIndex = index % SIDES + 1
		local color = SHADOW:Lerp(ICE, if index % 2 == 0 then 0.6 else 0.29)
		facet(model, lowerPoint, belly[index], belly[nextIndex], color)
		facet(model, belly[index], belly[nextIndex], shoulder[index], color:Lerp(SNOW, 0.11))
		facet(model, shoulder[index], belly[nextIndex], shoulder[nextIndex], color:Lerp(SNOW, 0.26))
		facet(model, shoulder[index], shoulder[nextIndex], tip, color:Lerp(SNOW, 0.25))
		if index % 2 == 0 then
			Build.stroke(
				model,
				"Crystal Edge Light",
				belly[index],
				shoulder[index],
				0.083,
				0.11,
				Enum.Material.Neon,
				ICE
			)
		end
	end

	orbitMotes(model, center)
end

function SpawnMonument.build(geometry: Folder, atmosphere: Model)
	pedestal(geometry)
	crown(atmosphere)
end

return SpawnMonument
