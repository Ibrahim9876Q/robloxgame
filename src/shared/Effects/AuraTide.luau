--!strict
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)

local Tide = {}
type Step = (number) -> ()

local function bubbles(pivot: BasePart, steps: { Step }, color: Color3)
	local beads: { Attachment } = table.create(9)
	local rims: { UIStroke } = table.create(9)
	local faces: { Frame } = table.create(9)
	local reflection = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.01),
		NumberSequenceKeypoint.new(0.34, 0.26),
		NumberSequenceKeypoint.new(0.62, 0.62),
		NumberSequenceKeypoint.new(1, 0.22),
	})
	local water = Color3.fromRGB(53, 171, 250)
	for i = 1, 9 do
		local bead = Fx.attach(pivot, Vector3.zero)
		bead.Name = "Rising Bubble"
		beads[i] = bead
		local gui = Instance.new("BillboardGui")
		local size = 0.39 + i * 0.034
		gui.Size = UDim2.fromScale(size, size)
		gui.LightInfluence = 0
		gui.Brightness = 1.2
		gui.MaxDistance = 90
		gui.Adornee = bead
		gui.Parent = bead
		local face = Instance.new("Frame")
		face.Size = UDim2.fromScale(0.89, 0.89)
		face.Position = UDim2.fromScale(0.055, 0.055)
		face.BackgroundColor3 = water
		face.BackgroundTransparency = 0.86
		face.Parent = gui
		faces[i] = face
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = face
		local rim = Instance.new("UIStroke")
		rim.Thickness = 1.5
		rim.Color = Fx.white
		rim.Parent = face
		rims[i] = rim
		local glint = Fx.gradient(rim, color, water)
		glint.Transparency = reflection
		glint.Rotation = 46
	end
	table.insert(steps, function(t)
		for i, bead in beads do
			local progress = (t * (0.31 + (i % 3) * 0.064) + i / #beads) % 1
			local a = i * 2.39996 + progress * 1.2
			local radius = 2.42 + (i % 3) * 0.37 + progress * 0.67 + 0.2 * math.sin(t * 2 + i)
			bead.Position = Vector3.new(
				radius * math.cos(a),
				0.36 + (4.2 + i % 3 * 0.29) * progress,
				radius * math.sin(a)
			)
			rims[i].Transparency = 0.10 + progress ^ 6 * 0.90
			faces[i].BackgroundTransparency = 0.86 + progress ^ 5 * 0.14
		end
	end)
end

local function waterRipples(pivot: BasePart, steps: { Step }, color: ColorSequence)
	local fades: { NumberSequence } = table.create(12)
	for i = 1, 12 do
		fades[i] = NumberSequence.new(0.19 + (i - 1) * 0.071)
	end
	for i = 1, 3 do
		local swell = Geometry.circle(pivot, color, 4, 1, 0.17, 0.83)
		local previous = 0
		table.insert(steps, function(t)
			local p = (t * 0.54 + i / 3) % 1
			Geometry.resize(
				swell,
				1.73 + 3.13 * p,
				t * 0.48,
				CFrame.new(0, 0.20 + (1 - p) * 0.28, 0)
					* CFrame.Angles(0.045 * math.sin(t * 1.9 + i), 0, 0.025)
			)
			local index = math.floor(p * 11) + 1
			if index ~= previous then
				previous = index
				for _, beam in swell.beams do
					beam.Transparency = fades[index]
				end
			end
		end)
	end
end

function Tide.build(pivot: BasePart, steps: { Step }, color: Color3)
	waterRipples(pivot, steps, ColorSequence.new(Color3.fromRGB(52, 177, 250), color))
	bubbles(pivot, steps, color)
end

return Tide
