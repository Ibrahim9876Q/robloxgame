--!strict
local Fx = require(script.Parent.Primitives)
local Sigil = require(script.Parent.Sigil)

local AuraSeal = {}

function AuraSeal.build(
	pivot: BasePart,
	radius: number,
	height: number,
	rotation: number,
	color: Color3,
	vortex: boolean?
): ((number, number) -> (), (Color3, Color3) -> ())
	local canvas = Sigil.canvas(pivot, radius * 2, CFrame.new(0, height, 0))
	local plate = canvas.Parent
	assert(plate and plate:IsA("BasePart"), "Aura projection needs a BasePart")
	local weld = plate:FindFirstChildOfClass("WeldConstraint")
	if weld then
		weld:Destroy()
	end
	plate.Anchored = true
	local rune = Sigil.image(canvas, if vortex then "vortex" else "rune", color, 0.96, 0.14, 2)
	local glow = Sigil.image(canvas, "glow", color, 0.87, 0.76, 1)
	return function(t, s)
		plate.CFrame = pivot.CFrame * CFrame.new(0, height * s, 0)
		plate.Size = Vector3.new(radius * 2 * s, 0.027, radius * 2 * s)
		rune.Rotation = t * rotation % 360
	end, function(tier, accent)
		rune.ImageColor3 = color:Lerp(tier, 0.09)
		glow.ImageColor3 = color:Lerp(accent, 0.14)
	end
end

function AuraSeal.compass(
	pivot: BasePart,
	color: Color3
): ((number, number) -> (), (Color3, Color3) -> ())
	local strokes: { Beam } = table.create(16)
	local points: { Attachment } = table.create(16)
	local shape = {
		Vector3.new(0, 0.14, -5.28),
		Vector3.new(0.25, 0.14, -3.87),
		Vector3.new(0, 0.14, -3.29),
		Vector3.new(-0.25, 0.14, -3.87),
	}
	for i = 1, 16 do
		points[i] = Fx.attach(pivot, Vector3.zero)
	end
	for i, point in points do
		local last = (math.floor((i - 1) / 4) + 1) * 4
		local beam = Fx.beam(
			point,
			points[if i == last then i - 3 else i + 1],
			ColorSequence.new(color),
			0.09,
			0.09
		)
		beam.Transparency = NumberSequence.new(0.34)
		beam.Segments = 1
		strokes[i] = beam
	end
	return function(t, s)
		for i, point in points do
			local quarter = math.floor((i - 1) / 4) * math.pi * 0.5
			local spin = CFrame.Angles(0, quarter + t * 0.27, 0)
			point.Position = spin:VectorToWorldSpace(shape[(i - 1) % 4 + 1] * s)
		end
	end, function(tier, accent)
		local palette = ColorSequence.new(color:Lerp(tier, 0.07), color:Lerp(accent, 0.12))
		for _, beam in strokes do
			beam.Color = palette
		end
	end
end

return AuraSeal
