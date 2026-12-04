--!strict

local Bounds = require(script.Parent.Parent.MapBounds)
local Geometry = require(script.Parent.Geometry)
local Placement = require(script.Parent.Placement)
local Relics = require(script.Parent.Relics)
local Themes = require(script.Parent.Themes)
local Trees = require(script.Parent.Trees)

local Clusters = {}
type Theme = Themes.Theme
local V = Vector3.new
local part = Geometry.partAt
local rock = Enum.Material.Rock
local stone = Enum.Material.Slate
local neon = Enum.Material.Neon
local disk = CFrame.Angles(0, 0, math.pi / 2)
local pale = Color3.fromRGB(255, 235, 218)

local function overlap(tree: Model, other: Model): boolean
	for _, a in tree:GetChildren() do
		if a:IsA("BasePart") then
			local aBox = Bounds.part(a)
			for _, b in other:GetChildren() do
				if b:IsA("BasePart") and Bounds.overlaps(aBox, Bounds.part(b)) then
					return true
				end
			end
		end
	end
	return false
end

function Clusters.grove(
	frame: CFrame,
	size: Vector3,
	theme: Theme,
	heightAt: Placement.Height,
	growth: number,
	withHero: boolean
): Model?
	local width = math.min(size.X, size.Z)
	if width < 22 then
		return nil
	end
	local model = Geometry.model(theme.name .. " Grove", frame)
	model:SetAttribute("MapProp", true)
	model:SetAttribute("DecorStyle", "grove")
	local trees: { Model } = {}
	local count = if growth < 1
		then 3
		elseif width >= 44 then 6
		elseif width >= 38 then 5
		elseif width >= 32 or Geometry.seed(frame.Position) % 3 == 0 then 4
		else 3
	-- Put the tallest canopy uphill of the two flanking crowns. A triangle reads as a grove
	-- from the path and leaves space for individual trunk ribbons under the outer canopies.
	local centers = {
		Vector2.new(0, -0.178),
		Vector2.new(-0.27, 0.23),
		Vector2.new(0.27, 0.20),
		Vector2.new(0.34, -0.30),
		Vector2.new(-0.34, -0.30),
		Vector2.new(0, 0.36),
	}
	for index = 1, count do
		local center = centers[index]
		local pose = Placement.groundFrame(
			frame * CFrame.new(center.X * size.X, 0, center.Y * size.Z),
			heightAt
		)
		if not pose then
			continue
		end
		local profile: Trees.Profile = if index == 1
			then (if withHero then "hero" else "garden")
			else "sapling"
		local scale = (
			if index == 1 then math.min(width / 23.5, 1.52) else math.min(width / 48, 0.84)
		) * growth
		local tree = Trees.make(pose, theme.name, scale, theme, profile)
		local box = Bounds.group(tree, pose)
		local clear = Placement.fitRatio(box, frame, size) >= 1
			and Placement.supported(box, pose, heightAt, 1.3)
			and Placement.footingsSupported(tree, heightAt)
		for _, existing in trees do
			if overlap(tree, existing) then
				clear = false
				break
			end
		end
		if clear then
			tree:SetAttribute(
				"DistrictLandmark",
				profile == "hero" and Placement.landmarkHeight(box, pose.Position)
			)
			tree.Parent = model
			table.insert(trees, tree)
		else
			tree:Destroy()
		end
	end
	if #trees < 3 then
		model:Destroy()
		return nil
	end
	model:SetAttribute("GroveTrees", #trees)
	model:SetAttribute("GroveHero", trees[1]:GetAttribute("DistrictLandmark") == true)
	return model
end

function Clusters.crag(model: Model, frame: CFrame, theme: Theme)
	for side = -1, 1 do
		local high = 5.2 - side * 1.1
		part(
			model,
			frame,
			"Fault Ridge",
			V(6.9, high, 6.2),
			V(side * 3.24, high * 0.4, side * 1.4),
			rock,
			theme.stone:Lerp(theme.bark, 0.32),
			CFrame.Angles(side * 0.17, side * 0.7, side * 0.12),
			Enum.PartType.Wedge
		)
		local crystal = frame
			* CFrame.new(side * 3.54, 1.82 + high * 0.2, side * 1.28)
			* CFrame.Angles(-0.13, side * 0.35, -side * 0.43)
		part(
			model,
			crystal,
			"Ridge Crystal",
			V(2.62, 5.8 + high * 0.55, 2.78),
			V(0, 2.5, 0),
			Enum.Material.Glacier,
			theme.tip,
			nil,
			Enum.PartType.Wedge
		)
		part(
			model,
			crystal,
			"Crystal Vein",
			V(0.54, 4.1, 0.59),
			V(0.3, 2.22, -0.7),
			neon,
			theme.glow,
			nil,
			Enum.PartType.Wedge
		)
	end
end

function Clusters.ruin(model: Model, frame: CFrame, theme: Theme)
	local mortar = theme.stone:Lerp(pale, 0.21)
	for _, side in { -1, 1 } do
		local x = side * 5.34
		local rise = if side < 0 then 10.65 else 7.83
		local tilt = side * 0.10
		Geometry.foundationAt(
			model,
			frame,
			"Ruin Foundation",
			V(4.05, 0.9, 3.88),
			V(x, 0.36, 0.5 * side),
			stone,
			theme.stone
		)
		local tower = frame
			* CFrame.new(x, 0.7, side * 0.5)
			* CFrame.Angles(side * 0.06, side * 0.11, tilt)
		part(
			model,
			tower,
			"Weathered Pillar",
			V(2.13, rise, 2.31),
			V(0, rise * 0.49, 0),
			rock,
			mortar
		)
		part(
			model,
			tower,
			"Broken Arch Shoulder",
			V(if side < 0 then 6.3 else 3.05, 1.94, 2.25),
			V(-side * 1.6, rise + 0.49, 0),
			stone,
			theme.stone,
			CFrame.Angles(0, -0.07, -side * 0.45),
			Enum.PartType.Wedge
		)
		part(
			model,
			tower,
			"Glowing Frieze",
			V(0.45, 2.25, 0.20),
			V(0, rise * 0.67, -1.18),
			neon,
			theme.glow
		)
	end
end

function Clusters.mushroomRing(model: Model, frame: CFrame, theme: Theme)
	for index = 0, 4 do
		local angle = index * math.pi * 2 / 5
		local radius = 4.15 + index % 2 * 0.53
		local stem = 2.6 + (index * 7 % 4) * 0.74
		local pose = frame
			* CFrame.new(math.sin(angle) * radius, -0.18, math.cos(angle) * radius)
			* CFrame.Angles(0, angle, 0.13)
		part(
			model,
			pose,
			"Spore Stalk",
			V(stem, 0.61, 0.61),
			V(0, stem / 2, 0),
			stone,
			theme.tip,
			disk,
			Enum.PartType.Cylinder
		)
		part(
			model,
			pose,
			"Luminous Mushroom Crown",
			V(3.1, 1.48 + stem * 0.13, 2.98),
			V(0, stem, 0),
			neon,
			theme.leaf:Lerp(theme.glow, 0.44 + index % 2 * 0.25),
			nil,
			Enum.PartType.Ball
		)
	end
end

function Clusters.monument(model: Model, frame: CFrame, theme: Theme)
	Geometry.foundationAt(
		model,
		frame,
		"Monument Footing",
		V(7.6, 0.93, 6.4),
		V(0, 0.31, 0),
		rock,
		theme.stone
	)
	part(model, frame, "Monument Step", V(6.0, 0.64, 4.88), V(0, 0.84, 0.24), stone, theme.paint)
	Relics.statue(model, frame * CFrame.new(0, 1.07, 0.48), theme, true)
end

function Clusters.heroStatue(model: Model, frame: CFrame, theme: Theme)
	local litStone = theme.stone:Lerp(theme.tip, 0.32)
	local brass = theme.paint:Lerp(pale, 0.24)
	local upright = CFrame.Angles(0, math.pi / 4, 0)
	Geometry.foundationAt(
		model,
		frame,
		"Sentinel Foundation",
		V(12.5, 1.40, 9.8),
		V(0, 0.15, 0),
		rock,
		theme.stone
	)
	part(model, frame, "Sentinel Terrace", V(10.65, 1.05, 8.45), V(0, 1.24, 0), stone, litStone)
	part(model, frame, "Ornate Seat", V(8.05, 1.11, 6.92), V(0, 2.23, 0), stone, brass)
	part(model, frame, "Guardian Mantle", V(4.73, 12.15, 4.52), V(0, 8.09, 0.25), stone, litStone)
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Sculpted Mantle Fold",
			V(3.44, 9.42, 3.76),
			V(side * 3.3, 10.83, 0.34),
			stone,
			brass,
			CFrame.Angles(0, side * 0.27, -side * 0.29),
			Enum.PartType.Wedge
		)
	end
	part(
		model,
		frame,
		"Sentinel Mask",
		V(4.05, 3.46, 3.46),
		V(0, 15.5, 0.16),
		stone,
		litStone,
		upright
	)
	part(
		model,
		frame,
		"Crown Jewel",
		V(2.67, 2.67, 2.67),
		V(0, 18.85, 0.02),
		neon,
		theme.glow,
		CFrame.Angles(0, math.pi / 4, math.pi / 4)
	)
	part(
		model,
		frame,
		"Heart Inlay",
		V(2.14, 2.14, 0.28),
		V(0, 11.70, -2.06),
		neon,
		theme.tip,
		CFrame.Angles(0, 0, math.pi / 4)
	)
end

function Clusters.pool(model: Model, frame: CFrame, theme: Theme)
	Geometry.foundationAt(
		model,
		frame,
		"Mineral Basin",
		V(0.52, 14.4, 11.7),
		V(0, 0.09, 0),
		rock,
		theme.stone,
		disk,
		Enum.PartType.Cylinder
	)
	local water = part(
		model,
		frame,
		"Glow Pool",
		V(0.11, 12.65, 10.14),
		V(0, 0.36, 0),
		neon,
		theme.glow:Lerp(theme.leaf, 0.6),
		disk,
		Enum.PartType.Cylinder
	)
	water.Transparency = 0.21
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Pool Shore",
			V(4.6, 1.15, 4.1),
			V(side * 4.05, 0.14, side * 2.56),
			rock,
			theme.stone,
			CFrame.Angles(0.18, side * 0.73, 0.08),
			Enum.PartType.Wedge
		)
	end
end

function Clusters.waterfall(model: Model, frame: CFrame, theme: Theme)
	Clusters.pool(model, frame, theme)
	for _, side in { -1, 1 } do
		part(
			model,
			frame,
			"Spring Escarpment",
			V(5.1, 13.2 - side * 1.7, 5.5),
			V(side * 4.3, 5.5, 3.19),
			rock,
			theme.stone,
			CFrame.Angles(0.04, side * 0.2, side * 0.13),
			Enum.PartType.Wedge
		)
	end
	part(model, frame, "Spring Ledge", V(7.24, 2.05, 3.87), V(0, 9.63, 3.71), rock, theme.stone)
	local sheet = part(
		model,
		frame,
		"Luminous Cascade",
		V(5.46, 10.52, 0.59),
		V(0, 5.47, 1.46),
		Enum.Material.Glass,
		theme.glow,
		CFrame.Angles(0.12, 0, 0)
	)
	sheet.Transparency = 0.28
	local glint = part(
		model,
		sheet.CFrame,
		"Falling Water Glint",
		V(0.28, 8.8, 0.07),
		V(-1.34, -0.18, -0.32),
		neon,
		theme.tip
	)
	glint.Transparency = 0.3
	part(
		model,
		frame,
		"Cascade Foam",
		V(4.72, 0.38, 2.09),
		V(0, 0.48, 0.4),
		neon,
		theme.tip,
		nil,
		Enum.PartType.Ball
	)
end

return Clusters
