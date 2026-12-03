--!strict
local Fx = require(script.Parent.Primitives)

local Relics = {}
local arc = math.pi * 2
local dark = Color3.fromRGB(11, 7, 27)

type Step = (number) -> ()

function Relics.orbit(
	pivot: BasePart,
	color: Color3,
	radius: number,
	count: number,
	steps: { Step },
	orb: boolean
)
	local bodies: { Part } = table.create(count)
	for i = 1, count do
		local size = if orb then Vector3.one * 0.55 else Vector3.new(0.31, 1.35, 0.32)
		local part = Fx.part(
			"Orbiting Relic",
			size,
			pivot.CFrame,
			color:Lerp(Fx.white, (i % 3) * 0.22),
			0.14
		)
		if orb then
			part.Shape = Enum.PartType.Ball
		end
		part.Parent = pivot
		bodies[i] = part
	end
	table.insert(steps, function(t)
		for i, part in bodies do
			local a = i * arc / count + t * (if orb then 0.91 else -0.64)
			local r = radius + 0.5 * math.sin(a * 3 + i)
			part.CFrame = pivot.CFrame
				* CFrame.new(
					math.cos(a) * r,
					2.6 + 1.9 * math.sin(a * 2 + t * 0.5),
					math.sin(a) * r
				)
				* CFrame.Angles(t + i, a, 0.55 * math.sin(a))
		end
	end)
end

function Relics.umbra(pivot: BasePart, color: Color3, steps: { Step })
	local palette = ColorSequence.new(Fx.white:Lerp(color, 0.45), color)
	local orb = Fx.part("Abyssal Orb", Vector3.one * 1.55, pivot.CFrame, dark, 0)
	orb.Shape = Enum.PartType.Ball
	orb.Material = Enum.Material.SmoothPlastic
	orb.Parent = pivot
	local sheen = Instance.new("Highlight")
	sheen.Adornee = orb
	sheen.FillTransparency = 1
	sheen.OutlineTransparency = 0.18
	sheen.OutlineColor = color
	sheen.DepthMode = Enum.HighlightDepthMode.Occluded
	sheen.Parent = orb
	local tether = Fx.attach(pivot, Vector3.zero)
	for i = 1, 3 do
		local a = i * arc / 3
		local edge = Fx.attach(pivot, Vector3.new(math.cos(a) * 6.7, 0.33, math.sin(a) * 6.7))
		local cord = Fx.beam(edge, tether, palette, 0.085, 0.29)
		cord.CurveSize0 = 2
		cord.CurveSize1 = 2.5
		cord.Transparency = NumberSequence.new(0.23, 0.12)
		local tip =
			Fx.attach(pivot, Vector3.new(math.cos(a + 0.36) * 4.3, 5.4, math.sin(a + 0.36) * 4.3))
		local claw = Fx.beam(edge, tip, ColorSequence.new(dark, color:Lerp(dark, 0.15)), 2.1, 0.03)
		claw.LightEmission = 0.18
		claw.CurveSize0 = 3.7
		claw.CurveSize1 = -4.5
		claw.Segments = 14
	end
	table.insert(steps, function(t)
		local a = t * 0.79
		local localPosition =
			Vector3.new(2.9 * math.cos(a), 6.25 + math.sin(t * 1.55) * 0.35, 2.9 * math.sin(a))
		tether.Position = localPosition
		orb.CFrame = pivot.CFrame * CFrame.new(localPosition)
	end)
end

return Relics
