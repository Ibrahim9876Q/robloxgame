--!strict

local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Placement = require(Shared.Mesh.BakedPlacement)
local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Mountain = require(script.Parent.FloorTwoLayout)
local Paths = require(script.Parent.MapPaths)

local MountainRoutes = {}
local TAG = "MountainRoute"
local UP = Vector3.yAxis
local DIM = Color3.fromRGB(62, 66, 82)

local function accentAnchor(part: BasePart, terrace: Mountain.Terrace)
	part:SetAttribute("MountainDestination", terrace.id)
	part:SetAttribute("MountainAccent", Build.zone(terrace.id).accent)
	CollectionService:AddTag(part, TAG)
end

local function sign(parent: Instance, index: number, terrace: Mountain.Terrace)
	local along = Mountain.point(index, 0.10)
	local ahead = Mountain.point(index, 0.15)
	local direction = ((ahead - along) * Vector3.new(1, 0, 1)).Unit
	local side = direction:Cross(UP)
	local base = along + side * (Mountain.width / 2 + 6) * (if index == 1 then -1 else 1)
	local height = assert(Layout.authoredHeightOnFloor(Mountain.floor, base), terrace.id)
	local foot = Vector3.new(base.X, height, base.Z)
	local frame = CFrame.lookAt(foot, foot - direction)
	local part = Build.anchor(parent, "Route Lettering", Vector3.new(13, 3, 0.05), frame + UP * 6.1)

	local surface = Instance.new("SurfaceGui")
	surface.Name = "Trail Sign"
	surface.CanvasSize = Vector2.new(520, 120)
	surface.LightInfluence = 0
	surface.MaxDistance = 112
	surface.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Destination"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Build.black
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Build.white
	label.TextSize = 45
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.Text = string.format("%02d  %s", index, string.upper(terrace.title))
	label.Parent = surface
	accentAnchor(part, terrace)

	local backing = Placement.place("props12/phase14_segment_marker", {
		name = "Trail Marker",
		parent = parent,
		cframe = frame,
		floor = Mountain.floor,
		fallbackShape = "None",
	})
	if backing then
		backing:SetAttribute("MapTrailSign", true)
	end
	local marker = Placement.place("props12/phase14_segment_marker_inlay", {
		name = "Trail Marker Inlay",
		parent = parent,
		cframe = frame,
		floor = Mountain.floor,
		color = DIM,
		material = Enum.Material.Neon,
		fallbackShape = "None",
	})
	if marker then
		accentAnchor(marker, terrace)
	end
end

local function arrows(parent: Instance, index: number, terrace: Mountain.Terrace)
	for _, progress in { 0.14, 0.42, 0.70, 0.93 } do
		local point = Mountain.point(index, progress)
		local direction = Mountain.point(index, progress + 0.01) - point
		local frame = CFrame.lookAt(point + UP * 0.08, point + UP * 0.08 + direction)
		Placement.place("props12/phase14_trail_arrow", {
			name = "Trail Arrow",
			parent = parent,
			cframe = frame,
			floor = Mountain.floor,
			fallbackShape = "None",
		})
		local inlay = Placement.place("props12/phase14_trail_arrow_inlay", {
			name = "Trail Arrow Inlay",
			parent = parent,
			cframe = frame,
			floor = Mountain.floor,
			color = DIM,
			material = Enum.Material.Neon,
			fallbackShape = "None",
		})
		if inlay then
			accentAnchor(inlay, terrace)
		end
	end
end

function MountainRoutes.build(parent: Instance)
	local route = Build.model(parent, "Mountain Trail", Enum.ModelStreamingMode.Persistent)
	route:SetAttribute("Floor", Mountain.floor)
	for index, terrace in Mountain.terraces do
		local segment = Build.model(route, terrace.title, Enum.ModelStreamingMode.Persistent)
		segment:SetAttribute("MountainSegment", index)
		segment:SetAttribute("MountainDestination", terrace.id)
		Paths.mountain(segment, index, Build.slate)
		sign(segment, index, terrace)
		arrows(segment, index, terrace)

		local key = "paths12/mountain_" .. terrace.id
		local options: Placement.Props = {
			name = "Blender Trail Inlay",
			parent = segment,
			floor = Mountain.floor,
			floorWide = true,
			color = DIM,
			material = Enum.Material.Neon,
			fallbackShape = "None",
		}
		local inlay = Placement.place(key, options)
		if inlay then
			accentAnchor(inlay, terrace)
		end
	end
end

return MountainRoutes
