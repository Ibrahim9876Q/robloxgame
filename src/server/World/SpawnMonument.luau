--!strict

local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Masonry = require(script.Parent.Masonry)
local PaleHollow = require(script.Parent.PaleHollow)
local Visuals = require(script.Parent.PropVisuals)

local SpawnMonument = {}
local base = Layout.monument
local BASE = Vector3.new(base.X, (Layout.heightOnFloor(1, base) or 0) + 0.43, base.Z)
local ARRIVAL = PaleHollow.arrival
local FRAME = CFrame.lookAt(BASE, Vector3.new(ARRIVAL.X, BASE.Y, ARRIVAL.Z))
local ICE = Color3.fromRGB(173, 223, 255)
local SNOW = Color3.fromRGB(246, 250, 255)
local FALLBACK_GROUP = "Spawn Monument"

local function nameplate(parent: Model)
	local panel = Build.part(
		parent,
		"Monument Nameplate",
		Vector3.new(18.8, 5.4, 0.66),
		FRAME * CFrame.new(0, 7.58, -1.07),
		Enum.Material.Slate,
		Build.black
	)
	Visuals.failureFallback(panel, FALLBACK_GROUP)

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
end

local function pedestal(parent: Folder)
	local monument = Build.model(parent, "Essence Monument", Enum.ModelStreamingMode.Atomic)
	local slab = Masonry.deck(
		monument,
		"Monument Plaza",
		BASE,
		12.6,
		12.3,
		1.4,
		Enum.Material.Slate,
		Build.charcoal
	)
	slab.CastShadow = false
	Visuals.failureFallback(slab, FALLBACK_GROUP)
	for _, step in
		{
			{ name = "Monument Lower Step", y = 0.25, radius = 5.6, height = 0.5 },
			{ name = "Monument Foot", y = 0.65, radius = 4.85, height = 0.32 },
		}
	do
		local collider = Build.disc(
			monument,
			step.name,
			BASE + Vector3.yAxis * step.y,
			step.radius,
			step.height,
			Enum.Material.Basalt,
			Build.slate,
			true
		)
		collider.CastShadow = false
		Visuals.failureFallback(collider, FALLBACK_GROUP)
	end
	for _, side in { -1, 1 } do
		local post = Build.part(
			monument,
			"Nameplate Post Proxy",
			Vector3.new(1.6, 9.42, 1.6),
			FRAME * CFrame.new(side * 3.42, 5.46, -0.1),
			Enum.Material.Basalt,
			Build.slate
		)
		Visuals.failureFallback(post, FALLBACK_GROUP)
	end
	Visuals.place(monument, "monument", FRAME, {
		name = "Carved Essence Monument",
		fallbackShape = "None",
		fallbackGroup = FALLBACK_GROUP,
	})
	Visuals.place(monument, "monument_inlay", FRAME, {
		name = "Monument Frost Inlay",
		material = Enum.Material.Neon,
		color = ICE,
		fallbackShape = "None",
	})
	nameplate(monument)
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

	Visuals.place(model, "crown", CFrame.new(center), {
		name = "Cut Essence Crown",
		fallbackColor = ICE,
	})
	Visuals.place(model, "crown_inlay", CFrame.new(center), {
		name = "Crystal Edge Light",
		material = Enum.Material.Neon,
		color = ICE,
		fallbackShape = "None",
	})

	orbitMotes(model, center)
end

function SpawnMonument.build(geometry: Folder, atmosphere: Model)
	pedestal(geometry)
	crown(atmosphere)
end

return SpawnMonument
