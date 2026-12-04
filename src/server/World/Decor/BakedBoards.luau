--!strict

local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local BakedPlacement = require(Mesh.BakedPlacement)
local BakedTrees = require(script.Parent.BakedTrees)
local Themes = require(script.Parent.Themes)

local BakedBoards = {}
local V = Vector3.new
local parchment = Color3.fromRGB(255, 239, 233)

local function trimPart(
	key: string,
	parent: Instance,
	name: string,
	pose: CFrame,
	scale: Vector3,
	color: Color3
): Part?
	local options: BakedPlacement.Props =
		{ name = name, parent = parent, cframe = pose, scale = scale, color = color }
	return BakedPlacement.place("propkit/" .. key, options)
end

function BakedBoards.frame(
	parent: Model,
	face: BasePart,
	accent: Color3,
	theme: Themes.Theme
): Part?
	local frame = face.CFrame
	local w, h, d = face.Size.X / 2, face.Size.Y / 2, face.Size.Z / 2
	local small = if h < 2.5 then 0.34 else 1
	local spread = if h < 2.5 then 0.36 elseif h < 5.1 then 0.69 else 1
	local trim = accent:Lerp(parchment, 0.64)
	local finish = theme.paint:Lerp(parchment, 0.61)
	local roofFrame = frame * CFrame.new(0, h + 0.59 * small, d + 0.15 * small)
	local roofSize = V((w + 1.71 * spread) / 1.16, 3.25 * small, small)
	local shell = trimPart("board_arch", parent, "Swept Crest Arch", roofFrame, roofSize, trim)
	if not shell then
		return nil
	end
	local inlayOptions: BakedPlacement.Props = {
		name = "Neon Crest Inlay",
		parent = parent,
		cframe = roofFrame,
		scale = roofSize,
		material = Enum.Material.Neon,
		color = accent,
	}
	BakedPlacement.place("propkit/board_inlay", inlayOptions)
	for _, side in { -1, 1 } do
		local blade = trimPart(
			"board_wing",
			parent,
			"Carved Side Wing",
			frame
				* CFrame.new(side * (w + 0.62 * spread), -h + 0.53 * small, 0)
				* CFrame.Angles(0, if side < 0 then math.pi else 0, 0),
			V(1.72 * spread, 2 * h + 0.24 * small, 1.50 * small + d),
			finish
		)
		if not blade then
			parent:ClearAllChildren()
			return nil
		end
		BakedTrees.light(
			parent,
			"Corner Gem",
			frame * CFrame.new(side * (w + 1.29 * spread), h - 0.24 * small, -d - 0.38 * small),
			V(0.96 * spread, 1.31 * small, 0.57 * small),
			accent
		)
	end
	local shield = trimPart(
		"board_crest",
		parent,
		"District Crest",
		frame * CFrame.new(0, h + 3.15 * small, 0),
		V(math.max(w * 0.21, 1.75 * small), 1.23 * small, d + small * 1.34),
		finish
	)
	if not shield then
		parent:ClearAllChildren()
	end
	return shield
end

function BakedBoards.plinth(parent: Model, frame: CFrame, size: Vector3, color: Color3): boolean
	local options: BakedPlacement.Props = {
		name = "Stationary Footing",
		cframe = frame,
		parent = parent,
		size = size,
		color = color:Lerp(parchment, 0.46),
	}
	local part = BakedPlacement.place("propkit/board_plinth", options)
	if not part then
		return false
	end
	if size.Z >= 1 then
		part.CanCollide, part.CanQuery = true, true
	end
	return true
end

return BakedBoards
