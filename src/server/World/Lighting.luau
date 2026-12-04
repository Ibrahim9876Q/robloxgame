--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Effects.Atmosphere.Palette)
local Build = require(script.Parent.Build)

local WorldLighting = {}
local NIGHT_FACE = "rbxasset://textures/AvatarEditorImages/DarkPixel.png"

function WorldLighting.apply(world: Folder): Model
	-- The Future equivalent (Realistic + PrioritizeLightingQuality) is a place property.
	Lighting.ClockTime = 21.2
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.7
	local fill = Palette.fill[1]
	Lighting.Ambient = fill.ambient
	Lighting.OutdoorAmbient = fill.outdoor
	Lighting.ColorShift_Top = Color3.fromRGB(15, 9, 7)
	Lighting.EnvironmentDiffuseScale = 0.44
	Lighting.EnvironmentSpecularScale = 0.62
	Lighting.ExposureCompensation = fill.exposure
	Lighting.FogColor = Color3.fromRGB(17, 15, 31)
	Lighting.FogStart = 1350
	Lighting.FogEnd = 6500
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.42

	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.Name = "Festival Sky"
	sky.CelestialBodiesShown = true
	-- The engine's default lower face contains the daylight-blue backdrop.
	sky.SkyboxBk = NIGHT_FACE
	sky.SkyboxDn = NIGHT_FACE
	sky.SkyboxFt = NIGHT_FACE
	sky.SkyboxLf = NIGHT_FACE
	sky.SkyboxRt = NIGHT_FACE
	sky.SkyboxUp = NIGHT_FACE
	sky.StarCount = 4800
	sky.SunAngularSize = 0
	sky.MoonAngularSize = 0
	sky.Parent = Lighting

	local existingBloom = Lighting:FindFirstChild("Neon Bloom")
	local bloom = if existingBloom and existingBloom:IsA("BloomEffect")
		then existingBloom
		else Instance.new("BloomEffect")
	bloom.Name = "Neon Bloom"
	bloom.Intensity = 0.65
	bloom.Size = 22
	bloom.Threshold = 1.14
	bloom.Parent = Lighting

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = Palette.gradeName
	grade.Brightness = fill.brightness
	grade.Contrast = fill.contrast
	grade.Saturation = fill.saturation
	grade.TintColor = Palette.tint
	grade.Parent = Lighting

	for _, effect in Lighting:GetChildren() do
		if effect:IsA("Atmosphere") then
			-- Colored haze is drawn as local nebula layers at fixed sky bearings.
			effect:Destroy()
		elseif effect:IsA("DepthOfFieldEffect") or effect:IsA("SunRaysEffect") then
			effect.Enabled = false
		end
	end

	-- SpawnMonument also parents its crown to this persistent model.
	return Build.model(world, "Atmosphere", Enum.ModelStreamingMode.Persistent)
end

return WorldLighting
