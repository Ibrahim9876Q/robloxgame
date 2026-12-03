--!strict

local Lighting = game:GetService("Lighting")

local Build = require(script.Parent.Build)
local SkyEffects = require(script.Parent.SkyEffects)

local WorldLighting = {}

local SKY_FLECK = "rbxasset://textures/particles/sparkles_main.dds"
local AURORA = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 255, 153)),
	ColorSequenceKeypoint.new(0.31, Color3.fromRGB(54, 223, 202)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(130, 117, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(247, 125, 227)),
})
local LAYER_WIDTH = { 0.27, 0.65, 1.18 }
local LAYER_TRANSPARENCY = { 0.31, 0.59, 0.79 }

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
	local first = attach(model, "Ribbon Origin", start, Vector3.new(1, 0.29, -0.54))
	local last = attach(model, "Ribbon Tip", finish, Vector3.new(1, 0.32, 0.54))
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
		beam.Brightness = 0.9
		beam.Color = AURORA
		beam.FaceCamera = true
		beam.Segments = 30
		beam.Width0 = width * LAYER_WIDTH[layer] * 0.79
		beam.Width1 = width * LAYER_WIDTH[layer] * 1.24
		beam.CurveSize0 = 190 + index * 12
		beam.CurveSize1 = 203 - index * 11
		beam:SetAttribute("Ribbon", index)
		beam:SetAttribute("Layer", layer)
		local transparency = LAYER_TRANSPARENCY[layer]
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, transparency + 0.12),
			NumberSequenceKeypoint.new(0.49, transparency),
			NumberSequenceKeypoint.new(0.73, transparency + 0.07),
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

function WorldLighting.apply(world: Folder): Model
	Lighting.ClockTime = 0.5
	Lighting.GeographicLatitude = 57
	-- Lift the ambient floor and use about a third of a stop more exposure.
	Lighting.Brightness = 1.9
	Lighting.Ambient = Color3.fromRGB(78, 80, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(98, 100, 135)
	Lighting.ColorShift_Top = Color3.fromRGB(20, 25, 43)
	Lighting.EnvironmentDiffuseScale = 0.62
	Lighting.EnvironmentSpecularScale = 0.76
	Lighting.ExposureCompensation = 0.17
	Lighting.FogColor = Color3.fromRGB(40, 48, 77)
	Lighting.FogStart = 180
	Lighting.FogEnd = 1400
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.48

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
	sky.MoonAngularSize = 25
	sky.Parent = Lighting

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Name = "Indigo Night"
	atmosphere.Color = Color3.fromRGB(33, 40, 68)
	atmosphere.Decay = Color3.fromRGB(17, 16, 42)
	atmosphere.Density = 0.135
	atmosphere.Offset = 0.16
	atmosphere.Haze = 0.24
	atmosphere.Glare = 0
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Neon Bloom"
	-- tuned in Studio playtest: stronger bloom turned essences and leaves into white blobs
	bloom.Intensity = 0.5
	bloom.Size = 20
	bloom.Threshold = 1.0
	bloom.Parent = Lighting

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Midnight Grade"
	grade.Brightness = 0.018
	grade.Contrast = 0.035
	grade.Saturation = -0.06
	grade.TintColor = Color3.fromRGB(239, 246, 255)
	grade.Parent = Lighting

	for _, effect in Lighting:GetChildren() do
		if effect:IsA("DepthOfFieldEffect") then
			effect.Enabled = false
		end
	end

	local model = Build.model(world, "Atmosphere", Enum.ModelStreamingMode.Persistent)
	for index = 1, 4 do
		local row = index - 1
		ribbon(
			model,
			index,
			Vector3.new(-425 + row * 17, 171 + row * 16, -262 - row * 29),
			Vector3.new(433 - row * 11, 184 + row * 17, -201 - row * 33),
			53 + row * 6
		)
	end
	ribbon(model, 5, Vector3.new(-399, 209, -603), Vector3.new(379, 232, -468), 92)
	stardust(model, Vector3.new(-94, 78, -95))
	stardust(model, Vector3.new(117, 119, -170))
	stardust(model, Vector3.new(-53, 148, -288))
	stardust(model, Vector3.new(81, 238, -439))
	SkyEffects.build(model)
	return model
end

return WorldLighting
