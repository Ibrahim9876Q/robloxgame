--!strict
local Workspace = game:GetService("Workspace")

local Air = require(script.Parent.AuraAir)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Textures = require(script.Parent.Textures)

local Crown = {}
type Step = (number) -> ()

local turn = math.pi * 2
local frames = 24
local palettes: { ColorSequence } = table.create(frames)
local colors: { Color3 } = table.create(frames)
local solidColors: { ColorSequence } = table.create(frames)
for i = 1, frames do
	local hue = (i - 1) / frames
	colors[i] = Color3.fromHSV(hue, 0.72, 1)
	solidColors[i] = ColorSequence.new(colors[i])
	palettes[i] = ColorSequence.new({
		ColorSequenceKeypoint.new(0, colors[i]:Lerp(Fx.white, 0.36)),
		ColorSequenceKeypoint.new(0.33, Color3.fromHSV((hue + 0.17) % 1, 0.66, 1)),
		ColorSequenceKeypoint.new(0.67, Color3.fromHSV((hue + 0.37) % 1, 0.78, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV((hue + 0.48) % 1, 0.79, 1)),
	})
end

local function halo(pivot: BasePart, crownHeight: number, steps: { Step })
	local band = Geometry.circle(pivot, Fx.rainbow, 8, 1, 0.36, 0.90)
	local rim = Geometry.circle(pivot, Fx.rainbow, 8, 0.72, 0.14, 0.94)
	local gems: { Part } = table.create(8)
	for i = 1, 8 do
		local gem = Fx.part(
			"Crown Prism",
			Vector3.new(0.27, if i % 2 == 0 then 0.98 else 0.62, 0.28),
			pivot.CFrame,
			Fx.white,
			0.12
		)
		gem.Parent = pivot
		gems[i] = gem
	end
	local last = -1
	table.insert(steps, function(t)
		local plane = CFrame.new(0, crownHeight + 0.27 * math.sin(t * 2.25), 0.26)
			* CFrame.Angles(-0.32, t * 0.29, 0.13 * math.sin(t * 0.85))
		Geometry.resize(band, 2.32, 0, plane)
		Geometry.resize(rim, 2.83, -t * 0.72, plane * CFrame.new(0, 0.32, 0))
		for i, gem in gems do
			local a = (i - 1) * turn / #gems
			gem.CFrame = pivot.CFrame
				* plane
				* CFrame.Angles(0, a, 0)
				* CFrame.new(2.24, 0.45, 0)
				* CFrame.Angles(0.4, 0, 0.29)
		end
		local tick = math.floor(t * 10)
		if tick ~= last then
			last = tick
			for i, gem in gems do
				local index = (tick + (i - 1) * 3) % frames + 1
				gem.Color = colors[index]
				band.beams[i].Color = solidColors[index]
				rim.beams[i].Color = palettes[(index + 5) % frames + 1]
			end
		end
	end)
end

local function ribbon(
	from: Attachment,
	to: Attachment,
	width0: number,
	width1: number,
	fade0: number,
	fade1: number
): Beam
	local beam = Fx.beam(from, to, Fx.rainbow, width0, width1)
	beam.Name = "Aurora Wing Ribbon"
	beam.Brightness = 1.12
	beam.LightEmission = 0.57
	beam.Segments = 12
	beam.Transparency = NumberSequence.new(fade0, fade1)
	beam.CurveSize0, beam.CurveSize1 = 1.85, 1.48
	return beam
end

local function wings(pivot: BasePart, height: number, steps: { Step })
	for side = -1, 1, 2 do
		for layer = 0, 4 do
			local a = Fx.attach(pivot, Vector3.zero)
			local b = Fx.attach(pivot, Vector3.zero)
			local c = Fx.attach(pivot, Vector3.zero)
			local broad = 0.67 + 0.15 * (4 - layer)
			local root = ribbon(a, b, 0.22, broad, 0.39, 0.27)
			local tip = ribbon(b, c, broad, 0.025, 0.27, 0.82)
			local trace = Fx.beam(a, c, Fx.rainbow, 0.1, 0.024)
			trace.Name = "Aurora Wing Filament"
			trace.CurveSize0, trace.CurveSize1 = 3.5, 3.95
			trace.Transparency = NumberSequence.new(0.45, 0.85)
			trace.Segments = 14
			local last = -1
			table.insert(steps, function(t)
				local beat = math.sin(t * 1.64 + layer * 0.38)
				local fan = CFrame.Angles(0, side * (beat * 0.20 + 0.06), 0)
				local low = height * 0.68 - layer * 0.17
				local start = Vector3.new(side * 0.68, low, 1.05 + layer * 0.09)
				local elbow = Vector3.new(
					side * (4.43 - layer * 0.37),
					low + 1.4 - layer * 0.3,
					1.53 + layer * 0.25
				)
				local endPoint = Vector3.new(
					side * (9.56 - layer * 0.89),
					low + 5.3 - layer * 1.03 + 0.49 * beat,
					1.24 + layer * 0.43
				)
				a.CFrame = fan
					* CFrame.fromMatrix(
						start,
						Vector3.new(side * 0.81, -0.56 + layer * 0.12, 0.24).Unit,
						Vector3.yAxis
					)
				b.CFrame = fan
					* CFrame.fromMatrix(
						elbow,
						Vector3.new(side * 0.97, 0.34 - layer * 0.04, 0.15).Unit,
						Vector3.yAxis
					)
				c.CFrame = fan
					* CFrame.fromMatrix(
						endPoint,
						Vector3.new(side * 0.59, 0.78 - layer * 0.13, -0.1).Unit,
						Vector3.yAxis
					)
				local tick = math.floor(t * 8)
				if tick ~= last then
					last = tick
					root.Color = palettes[(tick + layer * 4 + side * 3) % frames + 1]
					tip.Color = palettes[(tick + layer * 4 + side * 3 + 7) % frames + 1]
					trace.Color = palettes[(tick + layer * 4 + side * 3 + 13) % frames + 1]
				end
			end)
		end
	end
end

local function pillar(pivot: BasePart, steps: { Step })
	local bottom = Fx.attach(pivot, Vector3.new(0, 0.25, -0.85))
	local top = Fx.attach(pivot, Vector3.new(0, 15.2, -0.85))
	local tint = ColorSequence.new(Color3.fromRGB(255, 239, 200), Fx.white)
	local shaft = Fx.beam(bottom, top, tint, 6.3, 3.7)
	shaft.Name = "Celestial Light Pillar"
	Textures.bind(shaft, "glow")
	shaft.TextureMode = Enum.TextureMode.Stretch
	shaft.TextureSpeed = 0
	shaft.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(0.32, 0.50),
		NumberSequenceKeypoint.new(0.77, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	shaft.Brightness = 0.95
	shaft.LightEmission = 0.43
	local core = Fx.beam(bottom, top, ColorSequence.new(Fx.white), 2.6, 1.05)
	Textures.bind(core, "ray")
	core.TextureMode = Enum.TextureMode.Stretch
	core.TextureSpeed = 0
	core.LightEmission = 0.58
	core.Brightness = 1.05
	core.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.91),
		NumberSequenceKeypoint.new(0.25, 0.55),
		NumberSequenceKeypoint.new(0.61, 0.77),
		NumberSequenceKeypoint.new(1, 1),
	})
	table.insert(steps, function(t)
		local camera = Workspace.CurrentCamera
		if camera then
			local view = pivot.CFrame:PointToObjectSpace(camera.CFrame.Position)
			local lateral = Vector3.new(view.X, 0, view.Z + 0.85)
			shaft.Enabled = lateral:Dot(lateral) > 10
			core.Enabled = shaft.Enabled
		end
		shaft.Width0 = 6.3 + math.sin(t * 1.65) * 0.52
	end)
end

function Crown.build(pivot: BasePart, height: number, steps: { Step })
	halo(pivot, height + 1.58, steps)
	wings(pivot, height, steps)
	pillar(pivot, steps)
	local rim = Geometry.circle(
		pivot,
		ColorSequence.new(Color3.fromRGB(255, 174, 48), Color3.fromRGB(255, 233, 139)),
		18,
		0.72,
		0.19,
		0.81
	)
	table.insert(steps, function(t)
		Geometry.resize(rim, 10.65, t * 0.27, CFrame.new(0, 0.26, 0))
	end)
	for i = 1, 4 do
		local anchor, glitter = Air.layer(
			pivot,
			"star",
			Fx.rainbow,
			13,
			if i % 2 == 0 then 0.56 else 0.73,
			1.32,
			2.2,
			0.16,
			Vector3.zero
		)
		glitter.RotSpeed = NumberRange.new(-88, 88)
		Air.orbit(
			anchor,
			steps,
			if i % 2 == 0 then 5.5 else 8.45,
			2.7 + i * 1.29,
			0.94,
			i * turn / 4
		)
		Air.clearNearCamera(glitter, anchor, steps, 4.0)
	end
end

return Crown
