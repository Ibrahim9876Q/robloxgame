--!strict
local Fx = require(script.Parent.Primitives)

local Relics = {}
local arc = math.pi * 2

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

return Relics
