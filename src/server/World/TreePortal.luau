--!strict
-- Ref 19 and captures 01–02, normalized to 1920×1080:
-- The ring projects ~485×427 px, the lit opening fills ~72% of its diameter,
-- the six-step run is ~170×208, and the floating title is ~253×31.
-- Coal frame, pink-red step lips RGB(242,14,73), cold lamps RGB(219,252,255),
-- warm lamps RGB(246,171,148), 3 px dark title stroke. The vortex goes from
-- a near-black core RGB(11,0,7) to red RGB(207,50,67) and a white-hot rim.

local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)
local Visuals = require(script.Parent.PropVisuals)
local SurfaceArt = require(script.Parent.SurfaceArt)

local TreePortal = {}
local RED = Color3.fromRGB(242, 14, 73)
local WARM = Color3.fromRGB(255, 183, 154)
local FRAME = Color3.fromRGB(29, 22, 31)
local PORTAL_SCALE = 1.38
local CENTER_Y = 7.5 * PORTAL_SCALE
local DIAMETER = 14.7

local function stairs(model: Model, frame: CFrame, group: string)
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
		Visuals.failureFallback(tread, group)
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
	Visuals.failureFallback(threshold, group)
	Visuals.place(model, "portal_stairs", frame, {
		name = "Carved Portal Stair",
		fallbackGroup = group,
		fallbackShape = "None",
	})
	Visuals.place(model, "portal_stairs_inlay", frame, {
		name = "Portal Stair Engraving",
		material = Enum.Material.Neon,
		color = RED,
		fallbackShape = "None",
	})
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
	local group = "Tree Portal " .. court.Name
	local top = foundation.CFrame + Vector3.yAxis * (foundation.Size.Y * 0.5)
	SurfaceArt.mount(model, "portal_foundation", top, nil, nil, { foundation })
	frame = footing * CFrame.new(0, 0.3, 0)
	model:SetAttribute("MapPortal", court.Name)
	model:SetAttribute("MapFrame", frame)
	Props.portalRing(model, frame, PORTAL_SCALE, WARM, true)
	stairs(model, frame, group)

	local pivot = frame * CFrame.new(0, CENTER_Y, 0)
	for index, diameter in { DIAMETER, DIAMETER * 0.94, DIAMETER * 0.82 } do
		Props.portalHorizon(
			model,
			pivot * CFrame.new(0, 0, -0.13 * index),
			diameter,
			0.13,
			if index == 3 then Color3.fromRGB(14, 2, 19) elseif index == 2 then RED else WARM,
			index < 3
		)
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
