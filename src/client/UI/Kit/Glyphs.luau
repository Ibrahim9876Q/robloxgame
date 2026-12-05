--!strict
-- Refs 03–11 at 1080p: menu glyph silhouette ~58×58 px within an 88 px
-- button. Fill RGB (255, 255, 255), outline RGB (11, 8, 10), 2–3 px.
-- Header glyph ~40×40 px. Wallet glyph ~30 px at ~50% opacity.
local Gui = require(script.Parent.Parent.Components.Gui)
local IconArt = require(script.Parent.IconArt)
local Style = require(script.Parent.Style)
local Scope = require(script.Parent.Parent.Scope)

type Piece = IconArt.Piece
-- center x/y, width/height, clockwise angle, corner radius relative to the piece.
local drawings: { [string]: { Piece } } = {
	shop = {
		{ 0.53, 0.35, 0.68, 0.29, -7, 0.23 },
		{ 0.37, 0.40, 0.16, 0.57, -25, 0.5 },
		{ 0.15, 0.17, 0.20, 0.10, 0, 0.5 },
		{ 0.53, 0.61, 0.47, 0.10, 0, 0.5 },
		{ 0.41, 0.80, 0.17, 0.17, 0, 0.5 },
		{ 0.70, 0.80, 0.17, 0.17, 0, 0.5 },
	},
	runes = {
		{ 0.39, 0.34, 0.17, 0.44, 45, 0.04 },
		{ 0.61, 0.34, 0.17, 0.44, -45, 0.04 },
		{ 0.53, 0.61, 0.17, 0.72, -45, 0.04 },
		{ 0.48, 0.62, 0.17, 0.69, 45, 0.04 },
	},
	stats = {
		{ 0.50, 0.67, 0.70, 0.49, 0, 0.48 },
		{ 0.50, 0.28, 0.45, 0.45, 0, 0.5 },
	},
	titles = {
		{ 0.50, 0.21, 0.34, 0.24, 0, 0.48 },
		{ 0.50, 0.56, 0.63, 0.61, 0, 0.17 },
		{ 0.21, 0.64, 0.13, 0.26, 0, 0.23 },
		{ 0.79, 0.64, 0.13, 0.26, 0, 0.23 },
	},
	tree = {
		{ 0.5, 0.26, 0.78, 0.26, 0, 0.35 },
		{ 0.5, 0.45, 0.55, 0.55, 45, 0.025 },
	},
	classes = {
		{ 0.5, 0.36, 0.70, 0.47, 0, 0.14 },
		{ 0.5, 0.56, 0.51, 0.51, 45, 0.13 },
	},
	settings = {
		{ 0.50, 0.50, 0.71, 0.71, 0, 0.5 },
		{ 0.50, 0.50, 0.94, 0.18, 0, 0.15 },
		{ 0.50, 0.50, 0.94, 0.18, 45, 0.15 },
		{ 0.50, 0.50, 0.94, 0.18, 90, 0.15 },
		{ 0.50, 0.50, 0.94, 0.18, 135, 0.15 },
	},
	teleport = {
		{ 0.52, 0.52, 0.62, 0.79, 0, 0.50 },
	},
	runeDust = {
		{ 0.41, 0.58, 0.42, 0.42, 45, 0.04 },
		{ 0.74, 0.33, 0.24, 0.24, 45, 0.04 },
		{ 0.23, 0.23, 0.14, 0.14, 45, 0.04 },
		{ 0.77, 0.73, 0.12, 0.12, 45, 0.04 },
	},
	sparkle = {
		{ 0.50, 0.50, 0.31, 0.31, 45, 0 },
		{ 0.50, 0.50, 0.79, 0.10, 0, 0.50 },
		{ 0.50, 0.50, 0.10, 0.84, 0, 0.50 },
	},
}
local details: { [string]: { Piece } } = {
	titles = {
		{ 0.5, 0.20, 0.24, 0.12, 0, 0.5 },
		{ 0.5, 0.46, 0.57, 0.035, 0, 0.48 },
		{ 0.5, 0.46, 0.12, 0.12, 0, 0.23 },
		{ 0.5, 0.76, 0.37, 0.04, 0, 0.48 },
	},
	tree = {
		{ 0.50, 0.32, 0.69, 0.027, 0, 0 },
		{ 0.40, 0.51, 0.025, 0.47, -16, 0 },
		{ 0.60, 0.51, 0.025, 0.47, 16, 0 },
	},
	classes = { { 0.5, 0.47, 0.31, 0.31, 45, 0.09 } },
	settings = { { 0.5, 0.5, 0.32, 0.32, 0, 0.5 } },
	teleport = { { 0.52, 0.52, 0.43, 0.60, 0, 0.5 } },
}
-- Each dock mark is a single connected face, with one rim around its silhouette.
local dockDrawings: { [string]: { Piece } } = {
	shop = {
		{ 0.50, 0.61, 0.76, 0.57, 0, 0.12 },
		{ 0.50, 0.29, 0.34, 0.33, 0, 0.36 },
	},
	titles = {
		{ 0.50, 0.62, 0.70, 0.35, 0, 0.10 },
		{ 0.23, 0.44, 0.22, 0.22, 45, 0.04 },
		{ 0.50, 0.36, 0.33, 0.33, 45, 0.04 },
		{ 0.77, 0.44, 0.22, 0.22, 45, 0.04 },
	},
	stats = {
		{ 0.50, 0.77, 0.76, 0.16, 0, 0.12 },
		{ 0.21, 0.61, 0.18, 0.40, 0, 0.12 },
		{ 0.50, 0.50, 0.18, 0.62, 0, 0.12 },
		{ 0.79, 0.43, 0.18, 0.76, 0, 0.12 },
	},
	tree = {
		{ 0.50, 0.54, 0.18, 0.58, 0, 0.10 },
		{ 0.50, 0.48, 0.62, 0.14, 0, 0.10 },
		{ 0.24, 0.58, 0.16, 0.34, 0, 0.10 },
		{ 0.76, 0.58, 0.16, 0.34, 0, 0.10 },
		{ 0.50, 0.24, 0.30, 0.26, 0, 0.14 },
		{ 0.24, 0.73, 0.23, 0.21, 0, 0.14 },
		{ 0.76, 0.73, 0.23, 0.21, 0, 0.14 },
	},
	teleport = {
		{ 0.42, 0.50, 0.62, 0.20, 0, 0.15 },
		{ 0.64, 0.40, 0.44, 0.19, 45, 0.12 },
		{ 0.64, 0.60, 0.44, 0.19, -45, 0.12 },
	},
}
local dockDetails: { [string]: { Piece } } = {
	shop = { { 0.50, 0.30, 0.15, 0.13, 0, 0.35 } },
	settings = details.settings,
}
local aliases: { [string]: string } = {
	sett = "settings",
	inv = "titles",
	rune = "runes",
	skillTree = "tree",
	diamond = "tree",
	ascensionShards = "shards",
	coin = "token",
	star = "tokens",
	luck = "runeLuck",
	bulk = "runeBulk",
	speed = "runeSpeed",
	clone = "runeClone",
	time = "timePlayed",
	essenceMult = "essence",
	runeDustMult = "runeDust",
	energyMult = "energy",
	aetherMult = "aether",
	stardustMult = "stardust",
	moonstoneMult = "moonstone",
	nebulaMult = "nebulaGas",
	cometMult = "cometShards",
	solarMult = "solarFlux",
	voidMult = "voidMatter",
	starlightMult = "starlight",
	quasarMult = "quasarCores",
	stardust = "sparkle",
	starlight = "sparkle",
	rps = "sparkle",
	auraPower = "sparkle",
	rare = "sparkle",
	tokens = "token",
	starTokens = "token",
	robuxSpent = "robux",
	essenceCollected = "essence",
	runesOpened = "runes",
	runeIndex = "runes",
	titlesRolled = "crown",
	titleIndex = "crown",
	success = "check",
	error = "info",
	titleLuck = "runeLuck",
	runeSpeed = "energy",
	spawnSpeed = "energy",
	mineSpeed = "energy",
	comboWindow = "timePlayed",
	cometFrequency = "timePlayed",
	tickSpeed = "timePlayed",
	ascensions = "upgrades",
	rebirths = "upgrades",
	transcendences = "upgrades",
	autoAscend = "upgrades",
	spawnAmount = "runeBulk",
	fieldCapacity = "runeBulk",
	starCapacity = "runeBulk",
	starSpawnSpeed = "cometShards",
	galaxyFeedMult = "galaxy",
	siphonRange = "collectRange",
	shardMult = "shards",
	keepSpawnUpgrades = "classes",
	keepEssenceUpgrades = "classes",
}
local Glyphs = {}
local ROBUX_IMAGE = "rbxasset://textures/ui/common/robux@3x.png"

local function iconKey(name: string): string
	return aliases[name] or aliases[string.lower(name)] or name
end

local function piece(parent: Instance, shape: Piece, color: Color3, trim: number)
	local frame = Gui.frame(
		parent,
		"Silhouette",
		UDim2.fromScale(shape[3] - trim, shape[4] - trim),
		UDim2.fromScale(shape[1], shape[2])
	)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Rotation = shape[5]
	if shape[6] > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(shape[6], 0)
		corner.Parent = frame
	end
	return frame
end

function Glyphs.draw(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	tint: Color3?,
	pixelAligned: boolean?
): Frame
	local key = iconKey(name)
	local root = Gui.frame(parent, "Icon_" .. key, size, position)
	Gui.square(root)
	local color = tint or Style.white
	if key == "robux" then
		local image = Instance.new("ImageLabel")
		image.Name = "RobuxMark"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = ROBUX_IMAGE
		image.ImageTransparency = 0
		image.ImageColor3 = color
		image.Parent = root
	else
		local shapes = (if pixelAligned then dockDrawings[key] else nil)
			or drawings[key]
			or IconArt.shapes[key]
			or IconArt.shapes.essence
		local aligned: { { frame: Frame, shape: Piece, outline: boolean } } = {}
		local function draw(shape: Piece, fill: Color3, outline: boolean?)
			local frame = piece(root, shape, fill, if outline then -0.05 else 0)
			if pixelAligned then
				table.insert(aligned, { frame = frame, shape = shape, outline = outline == true })
			end
		end
		for _, shape in shapes do
			draw(shape, Style.black, true)
		end
		for _, shape in shapes do
			draw(shape, color)
		end
		local interior: { Piece }? = if pixelAligned
			then dockDetails[key]
			else details[key] or IconArt.details[key]
		if interior then
			for _, shape in interior do
				draw(shape, Style.black)
			end
		end
		if not pixelAligned and key == "stats" then
			draw(shapes[2], Style.black, true)
			draw(shapes[2], color)
		elseif not pixelAligned and key == "teleport" then
			draw({ 0.52, 0.51, 0.29, 0.12, 0, 0.17 }, color)
			draw({ 0.62, 0.45, 0.11, 0.23, -45, 0.17 }, color)
			draw({ 0.62, 0.57, 0.11, 0.23, 45, 0.17 }, color)
		end
		if pixelAligned then
			local function align()
				local dimension = root.Size.X.Offset
				if dimension <= 0 then
					return
				end
				local stroke = math.clamp(math.round(dimension / 29), 1, 3)
				for _, entry in aligned do
					local shape, frame = entry.shape, entry.frame
					local width = math.max(1, math.round(shape[3] * dimension))
					local height = math.max(1, math.round(shape[4] * dimension))
					local x = math.round(shape[1] * dimension - width / 2)
					local y = math.round(shape[2] * dimension - height / 2)
					local edge = if entry.outline then stroke else 0
					frame.AnchorPoint = Vector2.zero
					frame.Position = UDim2.fromOffset(x - edge, y - edge)
					frame.Size = UDim2.fromOffset(width + edge * 2, height + edge * 2)
				end
			end
			Scope.new(root).add(root:GetPropertyChangedSignal("Size"):Connect(align))
			align()
		end
	end
	return root
end

function Glyphs.icon(name: string): (Instance) -> Instance
	return function(parent)
		return Glyphs.draw(parent, name, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	end
end

function Glyphs.hasVisiblePieces(parent: Instance, name: string): boolean
	local icon = parent:FindFirstChild("Icon_" .. iconKey(name), true)
	if not icon or not icon:IsA("Frame") or not icon.Visible then
		return false
	end
	for _, child in icon:GetChildren() do
		if
			child:IsA("ImageLabel")
			and child.Visible
			and child.ImageTransparency < 1
			and child.Image ~= ""
		then
			return true
		end
		if
			child:IsA("Frame")
			and child.Visible
			and child.BackgroundTransparency < 1
			and child.BackgroundColor3 ~= Style.black
			and (child.Size.X.Scale > 0 or child.Size.X.Offset > 0)
			and (child.Size.Y.Scale > 0 or child.Size.Y.Offset > 0)
		then
			return true
		end
	end
	return false
end

function Glyphs.assertNoMissingFontGlyphs(icon: Instance)
	for _, part in icon:GetDescendants() do
		if
			part:IsA("TextLabel")
			and string.find(part.FontFace.Family:lower(), "montserrat", 1, true)
		then
			assert(
				not string.find(part.Text, "[\128-\255]"),
				"Non-ASCII Montserrat icon in " .. icon.Name
			)
		end
	end
end

function Glyphs.selfTest()
	local preview = Instance.new("Folder")
	local names: { [string]: boolean } = { robux = true }
	for name in drawings do
		names[name] = true
	end
	for name in IconArt.shapes do
		names[name] = true
	end
	for name in aliases do
		names[name] = true
	end
	for name in names do
		local icon = Glyphs.icon(name)(preview)
		assert(Glyphs.hasVisiblePieces(preview, name), "Icon has no visible art: " .. name)
		Glyphs.assertNoMissingFontGlyphs(icon)
		icon:Destroy()
	end
	preview:Destroy()
end

return Glyphs
