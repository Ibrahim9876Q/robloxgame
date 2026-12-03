--!strict

local Lighting = game:GetService("Lighting")

local Build = require(script.Parent.Build)

local WorldLighting = {}

local SKY_FLECK = "rbxasset://textures/particles/sparkles_main.dds"
local AURORA = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 255, 153)),
	ColorSequenceKeypoint.new(0.31, Color3.fromRGB(54, 223, 202)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(130, 117, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(247, 125, 227)),
})

local function attach(
	parent: Instance,
	name: string,
	position: Vector3,
	tangent: Vector3
): Attachment
	local mount = Build.anchor(parent, name, Vector3.one, CFrame.new(position))
	local right = tangent.Unit
	local back = right:Cross(Vector3.yAxis).Unit
	local attachment = Instance.new("Attachment")
	attachment.CFrame = CFrame.fromMatrix(Vector3.zero, right, back:Cross(right), back)
	attachment.Parent = mount
	return attachment
end

local function ribbon(model: Model, index: number, start: Vector3, finish: Vector3, width: number)
	local first = attach(model, "Ribbon Origin", start, Vector3.new(1, 0.48, -0.48))
	local last = attach(model, "Ribbon Tip", finish, Vector3.new(1, 0.61, 0.51))
	for layer = 1, 3 do
		local beam = Instance.new("Beam")
		beam.Name = if layer == 1
			then "Aurora Crest"
			elseif layer == 2 then "Aurora Curtain"
			else "Aurora Haze"
		beam.Attachment0 = first
		beam.Attachment1 = last
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 1
		beam.Color = AURORA
		beam.FaceCamera = true
		beam.Segments = 30
		beam.Width0 = width * layer * 0.24
		beam.Width1 = width * layer * 0.56
		beam.CurveSize0 = 190 + index * 19
		beam.CurveSize1 = 218 - index * 14
		beam:SetAttribute("Ribbon", index)
		beam:SetAttribute("Layer", layer)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.61 + layer * 0.08),
			NumberSequenceKeypoint.new(0.53, 0.54 + layer * 0.135),
			NumberSequenceKeypoint.new(0.77, 0.62 + layer * 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = first
	end
end

local function stardust(model: Model, position: Vector3)
	local cloud =
		Build.anchor(model, "Stardust Canopy", Vector3.new(232, 41, 220), CFrame.new(position))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Stardust"
	emitter.Texture = SKY_FLECK
	emitter.Shape = Enum.ParticleEmitterShape.Sphere
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	emitter.Lifetime = NumberRange.new(9, 15)
	emitter.Rate = 1.3
	emitter.Speed = NumberRange.new(0.05, 0.4)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Color = ColorSequence.new(Color3.fromRGB(208, 218, 250), Color3.fromRGB(185, 170, 239))
	emitter.Size = NumberSequence.new(0.81)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.26, 0.52),
		NumberSequenceKeypoint.new(0.7, 0.61),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 0.85
	emitter.LightInfluence = 0
	emitter.Parent = cloud
end

function WorldLighting.apply(world: Folder)
	Lighting.ClockTime = 0.5
	Lighting.GeographicLatitude = 25
	Lighting.Brightness = 2.05
	Lighting.Ambient = Color3.fromRGB(82, 81, 92)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 109, 121)
	Lighting.EnvironmentDiffuseScale = 0.43
	Lighting.EnvironmentSpecularScale = 0.72
	Lighting.ExposureCompensation = -0.08
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.34

	local existingSky = Lighting:FindFirstChildOfClass("Sky")
	local sky = existingSky or Instance.new("Sky")
	sky.Name = "Midnight Sky"
	sky.CelestialBodiesShown = true
	sky.SkyboxBk = "rbxasset://textures/sky/sky512_bk.tex"
	sky.SkyboxDn = "rbxasset://textures/sky/sky512_dn.tex"
	sky.SkyboxFt = "rbxasset://textures/sky/sky512_ft.tex"
	sky.SkyboxLf = "rbxasset://textures/sky/sky512_lf.tex"
	sky.SkyboxRt = "rbxasset://textures/sky/sky512_rt.tex"
	sky.SkyboxUp = "rbxasset://textures/sky/sky512_up.tex"
	sky.StarCount = 6200
	sky.SunAngularSize = 0
	sky.MoonTextureId = "rbxasset://sky/moon.jpg"
	sky.MoonAngularSize = 13.7
	sky.Parent = Lighting

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Name = "Violet Haze"
	atmosphere.Color = Color3.fromRGB(120, 122, 165)
	atmosphere.Decay = Color3.fromRGB(63, 46, 93)
	atmosphere.Density = 0.27
	atmosphere.Offset = 0.07
	atmosphere.Haze = 1.55
	atmosphere.Glare = 0
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Neon Bloom"
	bloom.Intensity = 0.37
	bloom.Size = 31
	bloom.Threshold = 0.93
	bloom.Parent = Lighting

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Midnight Grade"
	grade.Brightness = 0.026
	grade.Contrast = 0.12
	grade.Saturation = -0.19
	grade.TintColor = Color3.fromRGB(226, 232, 253)
	grade.Parent = Lighting

	for _, effect in Lighting:GetChildren() do
		if effect:IsA("DepthOfFieldEffect") then
			effect.Enabled = false
		end
	end

	local model = Build.model(world, "Atmosphere", Enum.ModelStreamingMode.Persistent)
	for index = 1, 5 do
		ribbon(
			model,
			index,
			Vector3.new(-433 + index * 17, 195 + index * 29, -562 + index * 98),
			Vector3.new(426 - index * 12, 216 + index * 24, -447 + index * 97),
			38 + index * 4
		)
	end
	stardust(model, Vector3.new(-91, 229, 51))
	stardust(model, Vector3.new(118, 247, -93))
	stardust(model, Vector3.new(-56, 265, -253))
	stardust(model, Vector3.new(83, 278, -424))
end

return WorldLighting
