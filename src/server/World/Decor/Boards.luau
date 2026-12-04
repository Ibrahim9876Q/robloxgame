--!strict

local CollectionService = game:GetService("CollectionService")

local BakedBoards = require(script.Parent.BakedBoards)
local Geometry = require(script.Parent.Geometry)
local Placement = require(script.Parent.Placement)
local Themes = require(script.Parent.Themes)
local SurfaceArt = require(script.Parent.Parent.SurfaceArt)
local BakedPlacement = require(game:GetService("ReplicatedStorage").Shared.Mesh.BakedPlacement)

local Boards = {}
local basalt = Enum.Material.Basalt
local slate = Enum.Material.Slate
local neon = Enum.Material.Neon
local V = Vector3.new
local iron = Color3.fromRGB(53, 50, 65)
local silver = Color3.fromRGB(176, 148, 139)
local signStone = Color3.fromRGB(61, 44, 68)
local moulding = {
	["Stone Mullion"] = true,
	["Luminous Mullion"] = true,
	["Carved Stone Rail"] = true,
	["Rail Inlay"] = true,
	Plinth = true,
	Crown = true,
	["Inset Post"] = true,
	["Info Inlay"] = true,
	["Info Footing"] = true,
	["Sign Inlay"] = true,
}

local function segment(
	parent: Instance,
	name: string,
	frame: CFrame,
	a: Vector2,
	b: Vector2,
	z: number,
	width: number,
	depth: number,
	material: Enum.Material,
	color: Color3
): Part
	local delta = b - a
	local center = a:Lerp(b, 0.5)
	return Geometry.part(
		parent,
		name,
		V(delta.Magnitude, width, depth),
		frame
			* CFrame.new(center.X, center.Y, z)
			* CFrame.Angles(0, 0, math.atan2(delta.Y, delta.X)),
		material,
		color
	)
end

local function faceFor(board: Model | BasePart): BasePart?
	if board:IsA("BasePart") then
		return board
	end
	local face = board:FindFirstChild("Face") or board:FindFirstChild("Sign") or board.PrimaryPart
	return if face and face:IsA("BasePart") then face else nil
end

local function removeOldFrame(face: BasePart)
	for _, child in face:GetChildren() do
		if child:IsA("BasePart") and moulding[child.Name] then
			child:Destroy()
		end
	end
	local parent = face.Parent
	if not parent or not face:FindFirstChild("Lettering") then
		return
	end
	local expectedInlay = face.CFrame:PointToWorldSpace(V(0, -face.Size.Y / 2 + 0.28, -0.32))
	for _, sibling in parent:GetChildren() do
		if
			sibling.Name == "Sign Inlay"
			and sibling:IsA("BasePart")
			and (sibling.Position - expectedInlay).Magnitude < 0.12
		then
			sibling:Destroy()
			break
		end
	end
end

function Boards.accent(face: BasePart, fallback: Color3): Color3
	local value = face:GetAttribute("BoardAccent")
	if typeof(value) == "Color3" then
		return value
	end
	for _, part in face:GetChildren() do
		if part:IsA("BasePart") and part.Material == neon then
			return part.Color
		end
	end
	if face:FindFirstChild("Lettering") and face.Parent then
		local expected = face.CFrame:PointToWorldSpace(V(0, -face.Size.Y / 2 + 0.28, -0.32))
		for _, item in face.Parent:GetChildren() do
			if
				item.Name == "Sign Inlay"
				and item:IsA("BasePart")
				and (item.Position - expected).Magnitude < 0.12
			then
				return item.Color
			end
		end
	end
	return fallback
end

local function emblem(crest: BasePart, theme: Themes.Theme, accent: Color3)
	local ink = accent:Lerp(Color3.new(1, 1, 1), 0.45)
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new("SurfaceGui")
		surface.Name = "District Emblem"
		surface.Face = side
		surface.LightInfluence = 0
		surface.CanvasSize = Vector2.new(140, 100)
		surface.MaxDistance = 290
		surface.Parent = crest
		local function mark(
			x: number,
			y: number,
			w: number,
			h: number,
			turn: number,
			round: boolean,
			color: Color3?
		)
			local piece = Instance.new("Frame")
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.Position, piece.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
			piece.Rotation, piece.BackgroundColor3, piece.BorderSizePixel = turn, color or ink, 0
			piece.Parent = surface
			if round then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.5, 0)
				corner.Parent = piece
			end
		end
		if theme.canopy == "blossom" then
			for petal = 0, 4 do
				local angle = petal * math.pi * 2 / 5 - math.pi / 2
				mark(
					70 + math.cos(angle) * 22,
					50 + math.sin(angle) * 22,
					27,
					20,
					math.deg(angle),
					true
				)
			end
			mark(70, 50, 13, 13, 0, true, theme.glow)
		elseif theme.name == "Frostmoon" then
			mark(67, 49, 55, 55, 0, true)
			mark(83, 40, 45, 45, 0, true, crest.Color)
		elseif theme.name == "Solar" then
			for ray = 0, 7 do
				local angle = ray * math.pi / 4
				mark(
					70 + math.cos(angle) * 30,
					50 + math.sin(angle) * 30,
					15,
					6,
					math.deg(angle),
					false
				)
			end
			mark(70, 50, 35, 35, 0, true)
		elseif theme.canopy == "fan" then
			mark(70, 49, 35, 35, 45, false)
			mark(70, 49, 23, 23, 45, false, crest.Color)
			for _, wing in { -1, 1 } do
				mark(70 + wing * 28, 62, 17, 7, wing * -39, false)
			end
		else
			mark(70, 50, 18, 54, 0, false)
			mark(70, 49, 39, 39, 45, false)
			for _, wing in { -1, 1 } do
				mark(70 + wing * 35, 62, 11, 11, 45, false)
			end
		end
	end
end

local function plinthCourse(
	parent: Model,
	name: string,
	pose: CFrame,
	dimensions: Vector3,
	material: Enum.Material,
	color: Color3,
	heightAt: Placement.Height?,
	topLimit: number?,
	baked: boolean?
)
	if not heightAt then
		if not baked or not BakedBoards.plinth(parent, pose, dimensions, color) then
			Geometry.part(parent, name, dimensions, pose, material, color)
		end
		return
	end
	local oldBottom, oldTop = pose.Y - dimensions.Y / 2, pose.Y + dimensions.Y / 2
	local low, high = math.huge, -math.huge
	for x = -1, 1 do
		for z = -1, 1 do
			local point =
				pose:PointToWorldSpace(V(x * dimensions.X * 0.46, 0, z * dimensions.Z * 0.46))
			local y = heightAt(point)
			if y then
				low, high = math.min(low, y), math.max(high, y)
			end
		end
	end
	local bottom = if low < math.huge then math.min(oldBottom, low - 0.33) else oldBottom
	local top = if topLimit then math.min(topLimit, math.max(oldTop, high + 0.10)) else oldTop
	local frame = pose + Vector3.yAxis * ((top + bottom) / 2 - pose.Y)
	local size = V(dimensions.X, top - bottom, dimensions.Z)
	if not baked or not BakedBoards.plinth(parent, frame, size, color) then
		Geometry.part(parent, name, size, frame, material, color)
	end
end

function Boards.frame(
	board: Model | BasePart,
	accent: Color3,
	theme: Themes.Theme?,
	ground: Placement.Height?
): Model?
	local face = faceFor(board)
	if not face then
		return nil
	end
	local existing = face:FindFirstChild("BoardFrame")
	if existing and existing:IsA("Model") then
		return if board:IsA("Model") then board else existing
	end
	removeOldFrame(face)
	local frame = face.CFrame
	local w, h, d = face.Size.X / 2, face.Size.Y / 2, face.Size.Z / 2
	local plaque = h < 2.5
	local s = if plaque then 0.34 else 1
	local wing = if plaque then s elseif h <= 5.1 then 0.62 else 0.93
	local stone = iron:Lerp(accent, 0.24)
	local carving = silver:Lerp(accent, 0.45)
	local back = d + 0.33 * s
	local moving = Geometry.model("BoardFrame", frame)
	local district = theme or Themes.get("pale_hollow")
	local shield: BasePart? = BakedBoards.frame(moving, face, accent, district)
	local baked = shield ~= nil
	if not shield then
		for _, side in { -1, 1 } do
			local shoulder = Vector2.new(side * (w + 1.49 * wing), h + 0.22 * s)
			local arch = Vector2.new(side * w * 0.52, h + 2.53 * s)
			local top = Vector2.new(side * w * 0.17, h + 3.96 * s)
			segment(
				moving,
				"Splayed Wing",
				frame,
				Vector2.new(side * (w + 0.64 * wing), -h - 0.13 * s),
				shoulder,
				back - 0.22 * s,
				1.18 * wing,
				1.25 * s,
				basalt,
				stone:Lerp(carving, 0.2)
			)
			if h > 5.1 then
				segment(
					moving,
					"Swept Arch",
					frame,
					shoulder,
					arch,
					back,
					0.91 * s,
					1.06 * s,
					slate,
					carving
				)
				segment(
					moving,
					"Crest Shoulder",
					frame,
					arch,
					top,
					back,
					0.84 * s,
					1.1 * s,
					slate,
					carving
				)
			else
				segment(
					moving,
					"Crest Rake",
					frame,
					shoulder,
					top,
					back,
					0.91 * s,
					1.06 * s,
					slate,
					carving
				)
			end
			Geometry.part(
				moving,
				"Corner Gem",
				V(0.93 * wing, 0.93 * wing, 0.61 * s),
				frame
					* CFrame.new(shoulder.X - side * 0.13 * wing, shoulder.Y, -d - 0.22 * s)
					* CFrame.Angles(0, 0, math.pi / 4),
				neon,
				accent
			)
		end
		if h > 5.1 then
			Geometry.part(
				moving,
				"Suspended Sill",
				V(2 * w + 1.55 * s, 0.48 * s, 1.12 * s),
				frame * CFrame.new(0, -h - 0.18 * s, back),
				basalt,
				stone
			)
		end
		shield = Geometry.part(
			moving,
			"District Crest",
			V(math.max(w * 0.39, 3.35 * s), 2.38 * s, 0.96 * s),
			frame * CFrame.new(0, h + 3.64 * s, back - 0.14),
			slate,
			signStone:Lerp(district.paint, 0.42)
		)
	end
	local crest = assert(shield, "Board crest was not built")
	moving.PrimaryPart = crest
	emblem(crest, district, accent)

	local plinth = Geometry.model("BoardPlinth", frame)
	local retainingFoot = face:FindFirstChild("Board Retaining Foot")
	if retainingFoot and retainingFoot:IsA("BasePart") then
		retainingFoot.Parent = plinth
		local size = retainingFoot.Size
		local options: BakedPlacement.Props = {
			name = "Baked Board Retaining Foot",
			parent = plinth,
			cframe = retainingFoot.CFrame * CFrame.new(0, size.Y / 2, 0),
			scale = size / V(18, 1.6, 3.8),
			color = Color3.new(1, 1, 1):Lerp(accent, 0.24),
			floorWide = true,
			fallbackShape = "None",
		}
		if BakedPlacement.place("paths12/board_retaining_foot", options) then
			SurfaceArt.hide(retainingFoot)
		end
	end
	local mountY = if plaque then -h - 0.37 else -h - 0.92
	local footSize = V(
		if plaque then w * 1.52 else 2 * w + (if baked then 3.16 * wing else 2.35),
		if plaque then 0.17 else 0.66,
		if plaque then 0.74 else (if baked then 3.78 else 3.15)
	)
	local footing = frame * CFrame.new(0, mountY, if plaque then 0.56 else 0.25)
	plinthCourse(
		plinth,
		"Stationary Footing",
		footing,
		footSize,
		basalt,
		stone,
		if plaque then nil else ground,
		nil,
		baked
	)
	if not plaque and not baked then
		plinthCourse(
			plinth,
			"Lower Approach Step",
			frame * CFrame.new(0, -h - 0.97, -0.17),
			V(2 * w + 3.16 * wing, 0.32, 3.78),
			slate,
			carving:Lerp(stone, 0.55),
			ground,
			footing.Y + footSize.Y / 2 - 0.09
		)
	end
	plinth.Parent = board.Parent or face

	local animate: Model
	if board:IsA("Model") then
		board.PrimaryPart = face
		moving.Parent = face
		animate = board
	else
		local reference = Instance.new("ObjectValue")
		reference.Name, reference.Value = "BoardFace", face
		reference.Parent = moving
		moving.Parent = face
		animate = moving
	end
	face:SetAttribute("BoardAccent", accent)
	CollectionService:AddTag(animate, "FloatingBoard")
	return animate
end

return Boards
