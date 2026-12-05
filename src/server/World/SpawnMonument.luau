--!strict

local CollectionService = game:GetService("CollectionService")
local Rules = require(game:GetService("ReplicatedStorage").Shared.GlobalLeaderboard)
local Build = require(script.Parent.Build)
local Layout = require(script.Parent.Layout)
local Masonry = require(script.Parent.Masonry)
local MonumentClearance = require(script.Parent.MonumentClearance)
local PaleHollow = require(script.Parent.PaleHollow)
local Visuals = require(script.Parent.PropVisuals)
local SurfaceArt = require(script.Parent.SurfaceArt)

local SpawnMonument = {}
local base = Layout.monument
local BASE = Vector3.new(base.X, (Layout.heightOnFloor(1, base) or 0) + 0.43, base.Z)
local ARRIVAL = PaleHollow.arrival
local FRAME = CFrame.lookAt(BASE, Vector3.new(ARRIVAL.X, BASE.Y, ARRIVAL.Z))
local ICE = Color3.fromRGB(137, 220, 255)
local NAME_SIZE = Vector2.new(29, 6.5)
local BOARD_SIZE = Vector2.new(21, 13.4)

local function face(parent: Model, name: string, frame: CFrame, size: Vector2): BasePart
	-- The separate, queryable face keeps the surface interactive when EditableMesh is unavailable.
	local depth = 0.12
	return Build.anchor(
		parent,
		name,
		Vector3.new(size.X, size.Y, depth),
		frame * CFrame.new(0, 0, depth / 2 - 0.02)
	)
end

local function trim(parent: Model, key: string, frame: CFrame, scale: Vector3, accent: Color3)
	Visuals.place(parent, key, frame, { scale = scale, fallbackShape = "None" })
	Visuals.place(parent, key .. "_inlay", frame, {
		scale = scale,
		material = Enum.Material.Neon,
		color = accent,
		fallbackShape = "None",
	})
end

local function sign(parent: Model)
	local frame = FRAME * CFrame.new(0, 10.5, 0)
	trim(
		parent,
		"phase14_spawn_sign",
		frame,
		Vector3.new(NAME_SIZE.X / 36, NAME_SIZE.Y / 8, 1),
		ICE
	)
	local panel = face(parent, "Monument Nameplate", frame, NAME_SIZE)
	local display = Instance.new("SurfaceGui")
	display.Name = "Monument Lettering"
	display.Face = Enum.NormalId.Front
	display.CanvasSize = Vector2.new(1440, 323)
	display.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	display.LightInfluence = 0
	display.MaxDistance = 300
	display.Parent = panel

	local backing = Instance.new("Frame")
	backing.Name = "Lettering Backdrop"
	backing.Size = UDim2.fromScale(1, 1)
	backing.BackgroundColor3 = Color3.fromRGB(18, 25, 36)
	backing.BorderSizePixel = 0
	backing.Parent = display

	local wordmark = Instance.new("TextLabel")
	wordmark.Name = "Game Name"
	wordmark.AnchorPoint = Vector2.new(0.5, 0.5)
	wordmark.Position = UDim2.fromScale(0.5, 0.5)
	wordmark.Size = UDim2.fromScale(0.93, 0.86)
	wordmark.BackgroundTransparency = 1
	wordmark.FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	wordmark.Text = "ESSENCE INCREMENTAL"
	wordmark.TextColor3 = Color3.new(1, 1, 1)
	wordmark.TextScaled = true
	wordmark.Parent = backing

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(246, 250, 255), ICE)
	gradient.Rotation = 90
	gradient.Parent = wordmark
end

local function board(parent: Model, category: Rules.Board, offset: Vector3, accent: Color3)
	local frame = FRAME * CFrame.new(offset)
	trim(parent, "phase14_leaderboard_frame", frame, Vector3.new(1, BOARD_SIZE.Y / 20, 1), accent)
	local panel = face(parent, category .. " Leaderboard", frame, BOARD_SIZE)
	panel.CanQuery = true
	panel:SetAttribute("BoardCategory", category)
	panel:SetAttribute("BoardAccent", accent)
	panel:SetAttribute("Floor", 1)
	CollectionService:AddTag(panel, Rules.TAG)
end

function SpawnMonument.build(geometry: Folder)
	local monument =
		Build.model(geometry, MonumentClearance.MODEL_NAME, Enum.ModelStreamingMode.Atomic)
	local slab = Masonry.deck(
		monument,
		"Monument Plaza",
		BASE,
		12.6,
		12.3,
		1.4,
		Enum.Material.Slate,
		Build.charcoal
	)
	SurfaceArt.hide(slab)

	sign(monument)
	board(monument, "Playtime", Vector3.new(32, 8.8, 0), ICE)
	board(monument, "Progress", Vector3.new(0, 26.5, 0), Color3.fromRGB(190, 141, 255))
	board(monument, "Spending", Vector3.new(-32, 8.8, 0), Color3.fromRGB(255, 192, 100))
end

return SpawnMonument
