--!strict
local Fx = require(script.Parent.Primitives)

local AuraFlames = {}
local tau = math.pi * 2

type Tongue = { foot: Attachment, tip: Attachment, glow: Beam, core: Beam }

function AuraFlames.rise(
	pivot: BasePart,
	primary: Color3,
	secondary: Color3,
	count: number
): (number, number) -> ()
	local tongues: { Tongue } = table.create(count)
	local hot = Color3.fromRGB(255, 103, 23)
	local plume = ColorSequence.new(secondary:Lerp(primary, 0.32), primary)
	local heart = ColorSequence.new(primary, hot)
	for i = 1, count do
		local foot = Fx.attach(pivot, Vector3.zero)
		local tip = Fx.attach(pivot, Vector3.zero)
		local glow = Fx.beam(foot, tip, plume, 0.82, 0.06)
		glow.Transparency = NumberSequence.new(0.22, 0.93)
		glow.Brightness = 1.15
		glow.Segments = 10
		local core = Fx.beam(foot, tip, heart, 0.38, 0.02)
		core.Transparency = NumberSequence.new(0.18, 0.96)
		core.Brightness = 1.05
		core.Segments = 10
		tongues[i] = { foot = foot, tip = tip, glow = glow, core = core }
	end

	local embers = Fx.particles(
		pivot,
		Fx.spark,
		ColorSequence.new(hot, primary),
		if count > 4 then 24 else 9,
		NumberRange.new(0.48, 1.03),
		NumberRange.new(4, 8),
		NumberSequence.new(0.47, 0.04)
	)
	embers.SpreadAngle = Vector2.new(31, 31)
	embers.Acceleration = Vector3.yAxis * 3.2
	embers.Drag = 2.3

	return function(t, s)
		for i, tongue in tongues do
			local a = i * tau / #tongues + t * 1.42
			local age = (t * (0.69 + i * 0.033) + i * 0.256) % 1
			local flare = math.sin(age * math.pi) ^ 0.7
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local start = d * ((1.28 + (i % 3) * 0.29) * s) + Vector3.yAxis * (0.17 + age * 1.9 * s)
			local tipRadius = 1.22 + math.sin(t * 3.1 + i) * 0.42
			local finish = Vector3.new(
				math.cos(a + 0.67) * tipRadius,
				0,
				math.sin(a + 0.67) * tipRadius
			) * s + Vector3.yAxis * (start.Y + (1.2 + 1.9 * flare) * s)
			local tangent = (Vector3.yAxis * 0.8 + d * 0.45).Unit
			tongue.foot.CFrame = CFrame.fromMatrix(start, tangent, d:Cross(tangent).Unit)
			tongue.tip.CFrame = CFrame.fromMatrix(
				finish,
				(Vector3.yAxis * 0.76 - d * 0.25).Unit,
				d:Cross(tangent).Unit
			)
			tongue.glow.CurveSize0 = (0.85 + 0.65 * flare) * s
			tongue.glow.CurveSize1 = 1.05 * s
			tongue.glow.Width0 = 0.94 * s * flare
			tongue.core.CurveSize0, tongue.core.CurveSize1 =
				tongue.glow.CurveSize0, tongue.glow.CurveSize1
			tongue.core.Width0 = 0.45 * s * flare
		end
	end
end

return AuraFlames
