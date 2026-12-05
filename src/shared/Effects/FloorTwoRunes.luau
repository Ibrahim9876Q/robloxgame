--!strict

local AuraLayers = require(script.Parent.AuraLayers)
local BlenderVfx = require(script.Parent.BlenderVfx)
local Fx = require(script.Parent.Primitives)

local FloorTwoRunes = {}

type Stream = { source: Attachment, beam: Beam }

local GLYPHS = 5
local GLYPH_STEP = 2 * math.pi / GLYPHS
local SPIRAL_TILT = CFrame.Angles(0.31, 0, -0.20)
local STREAK_FADE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.70),
	NumberSequenceKeypoint.new(0.45, 0.24),
	NumberSequenceKeypoint.new(1, 0.93),
})

local function orbitPoint(angle: number, radius: number, height: number): Vector3
	return Vector3.new(
		math.cos(angle) * radius,
		height + math.sin(angle * 2) * 0.49,
		math.sin(angle) * radius
	)
end

function FloorTwoRunes.mount(
	holder: BasePart,
	socket: Attachment,
	center: Vector3,
	color: Color3,
	secondary: Color3,
	reduced: boolean
): (number, number, number) -> ()
	local hot = color:Lerp(Fx.white, 0.58)
	local palette = ColorSequence.new(secondary:Lerp(color, 0.52), hot)
	local wisps = AuraLayers.mote(
		Fx.attach(holder, center - Vector3.yAxis * 2.7),
		"RuneVortexMotes",
		"star",
		palette,
		if reduced then 3 else 9,
		NumberRange.new(0.54, 1.12),
		NumberRange.new(1.7, 4.1),
		0.44
	)
	wisps.SpreadAngle = Vector2.new(43, 43)
	wisps.Acceleration = Vector3.yAxis * 3
	wisps.Brightness = 1.1

	local streams: { Stream } = {}
	if not reduced then
		for side = 1, 2 do
			local source = Fx.attach(holder, center)
			source.Name = "VortexEmitter" .. side
			local beam = Fx.beam(source, socket, palette, 0.27, 0.68)
			beam.Name = "RunicEnergyStream"
			beam.Segments = 10
			beam.CurveSize0 = if side == 1 then 4.3 else -4.3
			beam.CurveSize1 = if side == 1 then -1.15 else 1.15
			beam.Transparency = STREAK_FADE
			beam.Brightness = 1.35
			table.insert(streams, { source = source, beam = beam })
		end
	end

	local frame = holder.CFrame
	local spirals: { MeshPart } = {}
	local glyphs: { BasePart } = {}
	if not reduced then
		for index = 1, GLYPHS do
			local phase = (index - 1) * GLYPH_STEP
			local rune = Fx.part(
				"RunicOrbitFallback",
				Vector3.new(0.31, 0.45, 0.31),
				frame * CFrame.new(center + orbitPoint(phase, 4.7, 1.1)),
				hot,
				0.24
			)
			rune.Parent = holder
			glyphs[index] = rune
		end
	end

	local function drawSpirals()
		for index = 1, if reduced then 1 else 2 do
			local piece = BlenderVfx.clone("rune_swirl")
			if not piece then
				return
			end
			local part = piece.part
			part.Name = "RuneSwirl"
			part.Material = Enum.Material.Neon
			part.Color = if index == 1 then hot else color:Lerp(secondary, 0.22)
			part.Transparency = if reduced or index == 2 then 0.43 else 0.14
			BlenderVfx.resize(piece, Vector3.one * (if index == 1 then 1.13 else 0.83))
			part:PivotTo(frame * CFrame.new(center) * SPIRAL_TILT)
			part.Parent = holder
			spirals[index] = part
		end
	end

	local function drawGlyphs()
		for index, fallback in glyphs do
			local piece = BlenderVfx.clone("rune_glyph")
			if not piece then
				return
			end
			local part = piece.part
			part.Name = "OrbitingRuneGlyph"
			part.Material = Enum.Material.Neon
			part.Color = hot
			part.Transparency = 0.12
			part:PivotTo(fallback.CFrame)
			part.Parent = holder
			glyphs[index] = part
			fallback:Destroy()
		end
	end

	drawSpirals()
	drawGlyphs()
	local loaded = BlenderVfx.loaded:Connect(function(id: string)
		if not holder.Parent then
			return
		end
		if id == "rune_swirl" and #spirals == 0 then
			drawSpirals()
		elseif id == "rune_glyph" and glyphs[1] and glyphs[1].Name == "RunicOrbitFallback" then
			drawGlyphs()
		end
	end)
	holder.Destroying:Once(function()
		loaded:Disconnect()
	end)

	return function(now, lift, surge)
		if reduced then
			return
		end
		local core = center + Vector3.yAxis * lift
		for index, part in spirals do
			local direction = if index == 1 then 1 else -1
			local height = if index == 1 then -0.34 else 1.14
			part:PivotTo(
				frame
					* CFrame.new(core + Vector3.yAxis * height)
					* CFrame.Angles(0, now * 0.88 * direction + index * 1.9, 0)
					* SPIRAL_TILT
			)
			part.Transparency = (if index == 1 then 0.19 else 0.42) - 0.15 * surge
		end
		for index, glyph in glyphs do
			local phase = now * -0.9 + (index - 1) * GLYPH_STEP
			local p = core + orbitPoint(phase, 5.15 + surge * 0.42, 1.1)
			glyph:PivotTo(frame * CFrame.lookAt(p, core + Vector3.yAxis * (p.Y - core.Y)))
		end
		for index, stream in streams do
			local phase = now * 0.88 + index * math.pi
			local p = core + orbitPoint(phase, 4.8, -1.65)
			stream.source.CFrame = CFrame.fromMatrix(
				p,
				Vector3.new(-math.sin(phase), 0, math.cos(phase)),
				Vector3.yAxis
			)
			stream.beam.Width1 = 0.62 + 0.59 * surge
		end
	end
end

return FloorTwoRunes
