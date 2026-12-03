--!strict
local AuraLayers = require(script.Parent.AuraLayers)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local StationFx = {}

function StationFx.roll(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("RollDialEffect", CFrame.new(anchor.Position), anchor)
	local palette = ColorSequence.new(color, color:Lerp(Fx.white, 0.65))
	local canvas = Sigil.canvas(pivot, 12.8, CFrame.new(0, 0.72, 0))
	local lens = Sigil.image(canvas, "rune", color, 0.86, 0.34, 2)
	Sigil.image(canvas, "glow", color, 0.96, 0.61, 1)
	local halo = Geometry.circle(pivot, palette, 4, 0.66, 0.18, 0.8)
	AuraLayers.floor(pivot, palette, 7.65, if reduced then 3 else 7)
	AuraLayers.mote(
		Fx.attach(pivot, Vector3.yAxis * 0.65),
		"DialMotes",
		"star",
		palette,
		if reduced then 2 else 6,
		NumberRange.new(0.68, 1.25),
		NumberRange.new(1.25, 3.4),
		0.54
	)
	Motion.watch(pivot, if reduced then 15 else 60, function(t)
		lens.Rotation = t * 20 % 360
		local cycle = math.sin(t * 2.4)
		Geometry.resize(halo, 4.15 + 0.31 * cycle, t * 0.84, CFrame.new(0, 0.89 + 0.25 * cycle, 0))
	end)
	return pivot
end

function StationFx.lift(anchor: BasePart, color: Color3, reduced: boolean): Part
	local ground = anchor.Position.Y - anchor.Size.Y * 0.5
	local pose = CFrame.new(anchor.Position.X, ground, anchor.Position.Z) * anchor.CFrame.Rotation
	local pivot = Fx.pivot("LiftOptics", pose, anchor)
	local plate = Fx.part(
		"GateLens",
		Vector3.new(11.25, 11.25, 0.05),
		pose * CFrame.new(0, 7.35, 0),
		color,
		1
	)
	plate.Parent = pivot
	local panel = Sigil.surface(plate, Enum.NormalId.Front)
	local veil = Sigil.image(panel, "vortex", color, 0.98, 0.36, 2)
	local edge = Sigil.image(panel, "shockwave", color:Lerp(Fx.white, 0.32), 0.93, 0.58, 3)
	Sigil.image(panel, "glow", color, 0.89, 0.61, 1)
	local reverse = Sigil.surface(plate, Enum.NormalId.Back)
	local rear = Sigil.image(reverse, "vortex", color, 0.98, 0.38, 2)
	local from = Fx.attach(pivot, Vector3.yAxis * 0.25)
	local destination = anchor:GetAttribute("To")
	local origin = anchor:GetAttribute("From")
	local upward = typeof(destination) ~= "number"
		or typeof(origin) ~= "number"
		or destination > origin
	local endpoint = Fx.attach(pivot, Vector3.yAxis * (if upward then 220 else -220))
	local palette = ColorSequence.new(color:Lerp(Fx.white, 0.43), color)
	local shaft = Fx.beam(from, endpoint, palette, 5.7, 4.1)
	Textures.bind(shaft, "ray")
	shaft.TextureMode = Enum.TextureMode.Wrap
	shaft.TextureLength = 13
	shaft.TextureSpeed = if upward then 1.35 else -1.35
	shaft.Transparency = NumberSequence.new(0.63, 0.91)
	local motes = AuraLayers.mote(
		Fx.attach(pivot, Vector3.yAxis * 2),
		"LiftSparks",
		"star",
		palette,
		if reduced then 3 else 8,
		NumberRange.new(0.55, 1.3),
		NumberRange.new(5.5, 9.1),
		0.77
	)
	motes.SpreadAngle = Vector2.new(22, 22)
	motes.Acceleration = Vector3.yAxis * 4.5
	Motion.watch(pivot, if reduced then 15 else 60, function(t)
		veil.Rotation = t * 74 % 360
		rear.Rotation = -veil.Rotation
		edge.Rotation = t * -39 % 360
		edge.ImageTransparency = 0.51 + 0.14 * math.sin(t * 3.25)
		shaft.Width0 = 5.7 + 0.49 * math.sin(t * 2.4)
	end)
	return pivot
end

return StationFx
