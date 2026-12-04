--!strict
local Workspace = game:GetService("Workspace")

local Assets = require(script.Parent.Parent.Config.Assets)
local AuraLayers = require(script.Parent.AuraLayers)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Textures = require(script.Parent.Textures)

local ClassAuraShapes = {}
type Update = (time: number, scale: number) -> ()

local ink = Color3.fromRGB(5, 5, 7)
local red = Color3.fromRGB(255, 41, 64)
local cyan = Color3.fromRGB(30, 235, 255)
local floorFrame = CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2)
local rimFrame = CFrame.new(0, 0.16, 0)
local pillarFade = NumberSequence.new(0.24, 0.94)
local flashFade = NumberSequence.new(0.02, 0.7)
local fringeFade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.16),
	NumberSequenceKeypoint.new(0.64, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})

ClassAuraShapes.prismSpectrum = ColorSequence.new({
	ColorSequenceKeypoint.new(0, red),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 130, 37)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(255, 230, 62)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(70, 255, 122)),
	ColorSequenceKeypoint.new(4 / 6, cyan),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(89, 132, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(193, 79, 255)),
})

local function blackHole(pivot: BasePart, root: BasePart, violet: Color3): Update
	local hot = violet:Lerp(Fx.white, 0.36)
	local core = Cosmos.orb(pivot, "Abyssal Core", pivot.CFrame, 1.32, ink, 0)
	core.Material = Enum.Material.SmoothPlastic
	local silhouette = Instance.new("Highlight")
	silhouette.FillTransparency = 1
	silhouette.OutlineColor = violet
	silhouette.OutlineTransparency = 0.65
	silhouette.DepthMode = Enum.HighlightDepthMode.Occluded
	silhouette.Adornee = core
	silhouette.Parent = core

	local ringPalette = ColorSequence.new({
		ColorSequenceKeypoint.new(0, violet),
		ColorSequenceKeypoint.new(0.45, hot),
		ColorSequenceKeypoint.new(1, violet),
	})
	local ring = Geometry.circle(pivot, ringPalette, 4, 1, 0.11, 0.93)
	local cloud = Fx.pivot("Abyssal Infall Volume", pivot.CFrame, pivot)
	local dust = AuraLayers.mote(
		cloud,
		"Infall",
		"star",
		ColorSequence.new(violet, hot),
		9,
		NumberRange.new(0.53, 0.62),
		NumberRange.new(2.75, 3.05),
		0.24,
		{ id = Assets.Flipbooks.star.core, fallback = Fx.spark }
	)
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	dust.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	dust.SpreadAngle = Vector2.zero
	dust.LockedToPart = true
	dust.Orientation = Enum.ParticleOrientation.VelocityParallel
	dust.Rotation = NumberRange.new(0)
	dust.RotSpeed = NumberRange.new(0)
	dust.Brightness = 1.2

	local body =
		AuraLayers.volume(pivot, root, "Abyssal Discharge Volume", Vector3.new(2.4, 2.25, 2.15))
	local sparks =
		AuraLayers.lightning(body, ColorSequence.new(violet:Lerp(ink, 0.48)), 2.7, 4, true)
	sparks.Brightness = 0.9

	local drawnScale = -1
	return function(t, scale)
		local center = CFrame.new(0, math.max(5.9, 5.1 * scale) + 0.16 * math.sin(t * 2.3), 0)
		core.CFrame = pivot.CFrame * center
		cloud.CFrame = core.CFrame
		if math.abs(scale - drawnScale) > 0.025 then
			drawnScale = scale
			core.Size = Vector3.one * (1.32 * scale)
			cloud.Size = Vector3.one * (4.1 * scale)
			dust.Speed = NumberRange.new(2.75 * scale, 3.05 * scale)
		end
		ring.width = 0.11 * scale
		local plane = center * CFrame.Angles(0, t * 0.33, 0) * CFrame.Angles(0.38, 0, -0.54)
		Geometry.resize(ring, 1.16 * scale, t * 1.25, plane)
	end
end

function ClassAuraShapes.abyssal(
	pivot: BasePart,
	root: BasePart,
	violet: Color3,
	full: boolean
): Update
	-- Translucent so the floor reads through it: an opaque disc looked like a hole in the map.
	local disc = Fx.part("Abyssal Void Seal", Vector3.one, pivot.CFrame * floorFrame, ink, 0.45)
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.SmoothPlastic
	disc.Parent = pivot
	Fx.weld(disc, pivot)

	local rim = Geometry.circle(pivot, ColorSequence.new(violet), 4, 1, 0.075, 0.34)
	local updateCore = if full then blackHole(pivot, root, violet) else nil
	local drawnScale = -1
	return function(t, scale)
		if math.abs(scale - drawnScale) > 0.025 then
			drawnScale = scale
			local radius = 3.8 * scale
			disc.Size = Vector3.new(0.055, radius * 2, radius * 2)
			rim.width = 0.13 * scale
			Geometry.resize(rim, radius, 0, rimFrame)
		end
		if updateCore then
			updateCore(t, scale)
		end
	end
end

local function fringe(pivot: BasePart, color: Color3): (Beam, Attachment, Attachment)
	local base = Fx.attach(pivot, Vector3.zero)
	local tip = Fx.attach(pivot, Vector3.zero)
	local beam = Fx.beam(base, tip, ColorSequence.new(color), 0.62, 0.16)
	Textures.bind(beam, "ray")
	beam.TextureSpeed = 0
	beam.Transparency = fringeFade
	beam.LightEmission = 0.75
	return beam, base, tip
end

function ClassAuraShapes.prism(pivot: BasePart): Update
	local tip = Fx.attach(pivot, Vector3.zero)
	local axis =
		Fx.beam(Fx.attach(pivot, Vector3.zero), tip, ColorSequence.new(Fx.white), 1.7, 0.08)
	Textures.bind(axis, "ray")
	axis.TextureSpeed = 0
	axis.Transparency = pillarFade
	local left, leftBase, leftTip = fringe(pivot, red)
	local right, rightBase, rightTip = fringe(pivot, cyan)
	local start = os.clock()
	local flashing = false

	return function(t, scale)
		local camera = Workspace.CurrentCamera
		local rightVector = if camera then camera.CFrame.RightVector else Vector3.xAxis
		local flat = Vector3.new(rightVector.X, 0, rightVector.Z)
		local sideways = if flat.Magnitude > 0.01 then flat.Unit else Vector3.xAxis
		local spread = math.sqrt(scale)
		local top = Vector3.yAxis * (9.8 + 1.35 * scale)
		local baseOffset = sideways * (1.05 * spread)
		local tipOffset = sideways * (1.37 * spread)
		tip.Position = top
		leftBase.Position, rightBase.Position = -baseOffset, baseOffset
		leftTip.Position, rightTip.Position = top - tipOffset, top + tipOffset
		left.Width0, right.Width0 = 0.62 * spread, 0.62 * spread

		local flash = (t - start) % 4.2 >= 4.05
		if flash ~= flashing then
			flashing = flash
			axis.Transparency = if flash then flashFade else pillarFade
			axis.Brightness = if flash then 3.1 else 1.5
		end
		axis.Width0 = (if flash then 2.1 else 1.7) * spread
	end
end

function ClassAuraShapes.runes(pivot: BasePart, tint: Color3): Update
	local runes: { Attachment } = {}
	for i = 1, 3 do
		local point = Fx.attach(pivot, Vector3.zero)
		runes[i] = point
		local glyph = Instance.new("BillboardGui")
		glyph.Name = "ArcanistRune"
		glyph.Size = UDim2.fromScale(0.83, 0.83)
		glyph.LightInfluence = 0
		glyph.Brightness = 1.6
		glyph.MaxDistance = 72
		glyph.Parent = point
		local border = Instance.new("Frame")
		border.AnchorPoint = Vector2.new(0.5, 0.5)
		border.Position = UDim2.fromScale(0.5, 0.5)
		border.Size = UDim2.fromScale(0.54, 0.54)
		border.Rotation = 45
		border.BackgroundTransparency = 1
		border.Parent = glyph
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = tint
		stroke.Thickness = 1.6
		stroke.Parent = border
		local slash = Instance.new("Frame")
		slash.AnchorPoint = Vector2.new(0.5, 0.5)
		slash.Position = UDim2.fromScale(0.5, 0.5)
		slash.Size = UDim2.fromScale(0.1, 0.5)
		slash.Rotation = (i - 2) * 38
		slash.BorderSizePixel = 0
		slash.BackgroundColor3 = tint:Lerp(Fx.white, 0.58)
		slash.Parent = glyph
	end
	return function(now, scale)
		for i, point in runes do
			local angle = now * 0.67 + (i - 1) * math.pi * 2 / 3
			point.Position = Vector3.new(
				math.cos(angle) * 2.55,
				4.65 + math.sin(angle) * 0.64,
				math.sin(angle) * 2.55
			) * scale
		end
	end
end

return ClassAuraShapes
