--!strict

local Build = require(script.Parent.Build)

local SkyEffects = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FADE_FOG = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.89),
	NumberSequenceKeypoint.new(0.66, 0.92),
	NumberSequenceKeypoint.new(1, 1),
})

local function fogBank(model: Model, at: Vector3, size: Vector3, yaw: number, tint: Color3)
	local carrier =
		Build.anchor(model, "Ground Fog Carrier", size, CFrame.new(at) * CFrame.Angles(0, yaw, 0))
	local fog = Instance.new("ParticleEmitter")
	fog.Name = "Drifting Ground Fog"
	fog.Texture = SMOKE
	fog.Color = ColorSequence.new(Color3.fromRGB(174, 185, 211), tint)
	fog.Transparency = FADE_FOG
	fog.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 4.8),
		NumberSequenceKeypoint.new(0.62, 13),
		NumberSequenceKeypoint.new(1, 19),
	})
	fog.Squash = NumberSequence.new(-0.73)
	fog.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	fog.LightEmission = 0.16
	fog.LightInfluence = 0.12
	fog.EmissionDirection = Enum.NormalId.Right
	fog.Shape = Enum.ParticleEmitterShape.Box
	fog.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	fog.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	fog.Rate = 0.72
	fog.Lifetime = NumberRange.new(13, 19)
	fog.Speed = NumberRange.new(1.1, 2)
	fog.SpreadAngle = Vector2.new(6, 12)
	fog.Acceleration = Vector3.new(0.05, 0.01, -0.08)
	fog.LockedToPart = false
	fog:SetAttribute("AmbientRadius", 125)
	fog.Enabled = false
	fog.Parent = carrier
end

local function snowfall(model: Model, at: Vector3)
	local carrier = Build.anchor(model, "Pale Ash Canopy", Vector3.new(46, 9, 53), CFrame.new(at))
	local ash = Instance.new("ParticleEmitter")
	ash.Name = "Falling Pale Ash"
	ash.Texture = SPARKLE
	ash.Color = ColorSequence.new(Color3.fromRGB(247, 249, 255), Color3.fromRGB(194, 214, 246))
	ash.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.075),
		NumberSequenceKeypoint.new(0.36, 0.18),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	ash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.17, 0.32),
		NumberSequenceKeypoint.new(0.8, 0.47),
		NumberSequenceKeypoint.new(1, 1),
	})
	ash.LightEmission = 0.58
	ash.LightInfluence = 0.06
	ash.Shape = Enum.ParticleEmitterShape.Box
	ash.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	ash.EmissionDirection = Enum.NormalId.Bottom
	ash.Lifetime = NumberRange.new(8, 13)
	ash.Rate = 5
	ash.Speed = NumberRange.new(1.05, 2)
	ash.SpreadAngle = Vector2.new(14, 14)
	ash.Acceleration = Vector3.new(0.18, -0.17, 0.12)
	ash.Rotation = NumberRange.new(-180, 180)
	ash.RotSpeed = NumberRange.new(-18, 18)
	ash:SetAttribute("AmbientRadius", 105)
	ash.Enabled = false
	ash.Parent = carrier
end

local function lightShaft(model: Model, ground: Vector3, sky: Vector3, tint: Color3)
	local carrier = Build.anchor(model, "Light Shaft Carrier", Vector3.one, CFrame.new(ground))
	local toe = Instance.new("Attachment")
	toe.Parent = carrier
	local crown = Instance.new("Attachment")
	crown.Position = sky - ground
	crown.Parent = carrier

	local shaft = Instance.new("Beam")
	shaft.Name = "Mist Light Shaft"
	shaft.Attachment0 = crown
	shaft.Attachment1 = toe
	shaft.Color = ColorSequence.new(Color3.fromRGB(223, 226, 255), tint)
	shaft.FaceCamera = true
	shaft.LightEmission = 1
	shaft.LightInfluence = 0
	shaft.Brightness = 0.8
	shaft.Width0 = 2.4
	shaft.Width1 = 13
	shaft.Segments = 8
	shaft.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.23, 0.91),
		NumberSequenceKeypoint.new(0.68, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	})
	shaft.Parent = carrier
end

function SkyEffects.build(model: Model)
	local mist = Color3.fromRGB(166, 174, 209)
	fogBank(model, Vector3.new(-65, -1.7, -61), Vector3.new(46, 1.3, 18), -0.44, mist)
	fogBank(model, Vector3.new(-78, -1.2, -46), Vector3.new(28, 0.7, 15), 0.5, mist)
	fogBank(model, Vector3.new(22, 0.22, 44), Vector3.new(36, 0.85, 11), -0.54, mist)
	fogBank(model, Vector3.new(-19, 0.24, -31), Vector3.new(30, 1.1, 11), 2.5, mist)
	fogBank(
		model,
		Vector3.new(-30, 0.19, -160),
		Vector3.new(32, 1.3, 22),
		0.57,
		Build.zone("rune_sanctum").accent
	)
	fogBank(
		model,
		Vector3.new(-184, 3.35, 5),
		Vector3.new(32, 1, 19),
		-0.25,
		Build.zone("aura_shrine").accent
	)
	fogBank(model, Vector3.new(213, 24.55, 20), Vector3.new(34, 1.3, 11), 0.42, mist)
	fogBank(model, Vector3.new(101, 0.1, -19), Vector3.new(32, 0.8, 13), 1.1, mist)
	fogBank(
		model,
		Vector3.new(-20, 0.23, 211),
		Vector3.new(34, 1.2, 13),
		-0.55,
		Color3.fromRGB(176, 132, 229)
	)
	fogBank(
		model,
		Vector3.new(-30, 0.24, -393),
		Vector3.new(34, 1, 13),
		1.1,
		Build.zone("rift").accent
	)
	fogBank(model, Vector3.new(-58, -14, -378), Vector3.new(23, 1.25, 22), 0.28, mist)
	fogBank(
		model,
		Vector3.new(-14, 160.3, -383),
		Vector3.new(30, 1, 15),
		0.55,
		Build.zone("astral_field").accent
	)

	for _, x in { -27, 13, 39 } do
		snowfall(model, Vector3.new(x, 18, 2))
	end
	lightShaft(model, Vector3.new(-32, 1, -3), Vector3.new(-57, 44, -26), Build.white)
	lightShaft(model, Vector3.new(42, 1, -27), Vector3.new(22, 47, -44), Build.white)
	lightShaft(
		model,
		Vector3.new(-12, 0.8, -185),
		Vector3.new(-33, 42, -194),
		Build.zone("rune_sanctum").accent
	)
	lightShaft(
		model,
		Vector3.new(-181, 4, 2),
		Vector3.new(-190, 27, -5),
		Build.zone("aura_shrine").accent
	)
	lightShaft(
		model,
		Vector3.new(13, 0.8, 198),
		Vector3.new(-6, 43, 173),
		Color3.fromRGB(199, 147, 255)
	)
	lightShaft(
		model,
		Vector3.new(171, 25, -3),
		Vector3.new(196, 68, -13),
		Build.zone("storm_spire").accent
	)
	lightShaft(
		model,
		Vector3.new(-23, 161, -369),
		Vector3.new(-42, 202, -385),
		Build.zone("astral_field").accent
	)
end

return SkyEffects
