--!strict
-- Ref 19 and captures 01–02, normalized to 1920×1080:
-- The ring projects ~485×427 px, the lit opening fills ~72% of its diameter,
-- the six-step run is ~170×208, and the floating title is ~253×31.
-- Coal frame, pink-red step lips RGB(242,14,73), cold lamps RGB(219,252,255),
-- warm lamps RGB(246,171,148), 3 px dark title stroke. The vortex goes from
-- a near-black core RGB(11,0,7) to red RGB(207,50,67) and a white-hot rim.

local Build = require(script.Parent.Build)
local ModelKit = require(script.Parent.ModelKit)

local TreePortal = {}
local RED = Color3.fromRGB(242, 14, 73)
local CYAN = Color3.fromRGB(151, 238, 255)
local WARM = Color3.fromRGB(255, 183, 154)
local FRAME = Color3.fromRGB(29, 22, 31)
local PORTAL_SCALE = 1.38
local CENTER_Y = 7.5 * PORTAL_SCALE
local DIAMETER = 14.7

local function ring(model: Model, frame: CFrame)
	local kit = ModelKit.place("RingPortal", frame, PORTAL_SCALE, function(part)
		return part.Name == "Voussoir" or part.Name == "LightInset"
	end)
	if kit then
		kit.Name = "Segmented Ring"
		local lamp = 0
		for _, child in kit:GetDescendants() do
			if not child:IsA("BasePart") then
				continue
			end
			if child.Name == "LightInset" then
				lamp += 1
				child.Color = if lamp % 3 == 1 then CYAN elseif lamp % 3 == 2 then RED else WARM
			else
				child.Color = FRAME
			end
		end
		kit.Parent = model
		return
	end

	local pivot = frame * CFrame.new(0, CENTER_Y, 0)
	for index = 0, 13 do
		local pose = pivot * CFrame.Angles(0, 0, index * math.pi / 7) * CFrame.new(0, 9.04, 0)
		Build.part(model, "Segment", Vector3.new(4.2, 1.95, 2.3), pose, Enum.Material.Metal, FRAME)
		if index % 2 ~= 0 then
			continue
		end
		Build.part(
			model,
			"Inset Lamp",
			Vector3.new(2.9, 0.42, 0.15),
			pose * CFrame.new(0, 0, -1.17),
			Enum.Material.Neon,
			if index % 6 == 0 then CYAN elseif index % 6 == 2 then WARM else RED
		)
	end
end

local function stairs(model: Model, frame: CFrame)
	local pitch = 1.43
	local firstCenter = -9.32
	for index = 1, 6 do
		local height, z = index * 0.53, firstCenter + (index - 1) * pitch
		local tread = Build.part(
			model,
			"Stair",
			Vector3.new(8.4, height, pitch),
			frame * CFrame.new(0, height / 2, z),
			Enum.Material.Metal,
			FRAME,
			true
		)
		tread.CastShadow = false
		Build.part(
			model,
			"Stair Light",
			Vector3.new(8.05, 0.10, 0.15),
			frame * CFrame.new(0, height - 0.04, z - 0.74),
			Enum.Material.Neon,
			RED
		)
	end
	local landingLength = 2.7
	local landingZ = firstCenter + 5.5 * pitch + landingLength / 2
	local threshold = Build.part(
		model,
		"Portal Landing",
		Vector3.new(8.4, 3.18, landingLength),
		frame * CFrame.new(0, 1.59, landingZ),
		Enum.Material.Metal,
		FRAME,
		true
	)
	threshold.CastShadow = false
	for _, side in { -1, 1 } do
		local x = side * 4.13
		Build.stroke(
			model,
			"Stair Rail",
			(frame * CFrame.new(x, 2.06, -9.5)).Position,
			(frame * CFrame.new(x, 4.9, -1.95)).Position,
			0.24,
			0.24,
			Enum.Material.Metal,
			FRAME
		)
		for index = 0, 1 do
			Build.part(
				model,
				"Rail Post",
				Vector3.new(0.22, 1.65, 0.22),
				frame * CFrame.new(x, 1.3 + 2.72 * index, -9.5 + 7.54 * index),
				Enum.Material.Metal,
				FRAME
			)
		end
	end
end

local function title(parent: BasePart)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Upgrade Tree Title"
	billboard.Size = UDim2.fromScale(20, 2.45)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, CENTER_Y + 1.25, 0)
	billboard.MaxDistance = 125
	billboard.LightInfluence = 0
	billboard.Parent = parent

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new(
		"rbxasset://fonts/families/Montserrat.json",
		Enum.FontWeight.Heavy,
		Enum.FontStyle.Italic
	)
	label.Text = "UPGRADE TREE"
	label.TextScaled = true
	label.Parent = billboard

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(255, 215, 190), Color3.fromRGB(239, 46, 120))
	gradient.Rotation = 90
	gradient.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(17, 5, 15)
	stroke.Thickness = 3
	stroke.Transparency = 0.14
	stroke.Parent = label
end

function TreePortal.build(parent: Instance, court: BasePart, frame: CFrame)
	local model = Build.model(parent, "Upgrade Tree Portal", Enum.ModelStreamingMode.Atomic)
	local heading = frame.LookVector * Vector3.new(1, 0, 1)
	local footing = CFrame.lookAt(frame.Position, frame.Position + heading)
	local foundation = Build.part(
		model,
		"Portal Foundation",
		Vector3.new(21, 0.7, 12),
		footing * CFrame.new(0, -0.05, -4.55),
		Enum.Material.Basalt,
		FRAME,
		true
	)
	foundation.CastShadow = false
	frame = footing * CFrame.new(0, 0.3, 0)
	model:SetAttribute("MapPortal", court.Name)
	model:SetAttribute("MapFrame", frame)
	ring(model, frame)
	stairs(model, frame)

	local pivot = frame * CFrame.new(0, CENTER_Y, 0)
	for index, diameter in { DIAMETER, DIAMETER * 0.94, DIAMETER * 0.82 } do
		local disc = Build.part(
			model,
			"Event Horizon",
			Vector3.new(0.13, diameter, diameter),
			pivot * CFrame.new(0, 0, -0.13 * index) * CFrame.Angles(0, math.pi / 2, 0),
			if index == 3 then Enum.Material.SmoothPlastic else Enum.Material.Neon,
			if index == 3 then Color3.fromRGB(14, 2, 19) elseif index == 2 then RED else WARM
		)
		disc.Shape = Enum.PartType.Cylinder
	end

	local volume = Build.anchor(
		court,
		"PortalEntrance",
		Vector3.new(7.6, 6.8, 3.9),
		frame * CFrame.new(0, 5, -1.2)
	)
	local vortex = Build.anchor(
		volume,
		"PortalVortex",
		Vector3.new(DIAMETER, DIAMETER, 0.04),
		pivot * CFrame.new(0, 0, -0.66)
	)
	title(vortex)
end

return TreePortal
