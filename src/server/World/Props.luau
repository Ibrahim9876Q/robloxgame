--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local ModelKit = require(script.Parent.ModelKit)

local Props = {}
local FROST_GLASS = Color3.fromRGB(158, 195, 227)
local PALE_CRYSTAL = Color3.fromRGB(192, 210, 228)
local FAINT_ICE = Color3.fromRGB(161, 211, 245)

function Props.rock(parent: Instance, position: Vector3, scale: number, rng: Random)
	local packed = ModelKit.place(
		"Rock",
		CFrame.new(position) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
		scale
	)
	if packed then
		packed.Parent = parent
		return
	end
	for index = 1, 3 do
		local offset = Vector3.new(
			rng:NextNumber(-1.5, 1.5),
			rng:NextNumber(0.08, 0.34),
			rng:NextNumber(-1.5, 1.5)
		) * scale
		local frame = CFrame.new(position + offset)
			* CFrame.Angles(
				rng:NextNumber(-0.45, 0.45),
				rng:NextNumber(0, 2 * math.pi),
				rng:NextNumber(-0.5, 0.5)
			)
		local size = Vector3.new(
			rng:NextNumber(1.65, 3.6),
			rng:NextNumber(0.9, 2.15),
			rng:NextNumber(1.75, 3.5)
		) * scale
		Build.wedge(
			parent,
			"Fractured Slate",
			size,
			frame,
			Enum.Material.Slate,
			if index == 1 then Build.slate else Build.charcoal
		)
	end
end

function Props.shard(
	parent: Instance,
	position: Vector3,
	height: number,
	width: number,
	frame: CFrame,
	material: Enum.Material,
	color: Color3
): (Part, WedgePart)
	local pose = CFrame.new(position) * frame
	local tip = pose * CFrame.new(0, height * 0.77, 0)
	local prism = Build.part(
		parent,
		"Crystal Prism",
		Vector3.new(width, height * 0.74, width),
		pose * CFrame.new(0, height * 0.37, 0),
		material,
		color
	)
	local facet = Build.wedge(
		parent,
		"Crystal Facet",
		Vector3.new(width, height * 0.26, width),
		tip * CFrame.new(0, height * 0.1, 0),
		material,
		color
	)
	return prism, facet
end

local function crystalLeaf(
	parent: Instance,
	pose: CFrame,
	length: number,
	width: number,
	clear: boolean
): WedgePart
	local facet = Build.wedge(
		parent,
		"Crystal Leaf Facet",
		Vector3.new(width, length, width * 1.36),
		pose * CFrame.new(0, length / 2, 0),
		if clear then Enum.Material.Glass else Enum.Material.SmoothPlastic,
		if clear then FROST_GLASS else PALE_CRYSTAL
	)
	facet.Transparency = if clear then 0.24 else 0.08
	facet.Reflectance = if clear then 0.04 else 0.1
	return facet
end

local function iceTip(parent: Instance, pose: CFrame, length: number, width: number)
	local tip = Build.wedge(
		parent,
		"Crystal Leaf Tip",
		Vector3.new(width * 0.33, length * 0.22, width * 0.42),
		pose * CFrame.new(0, length * 0.92, width * 0.62),
		Enum.Material.Neon,
		FAINT_ICE
	)
	tip.Transparency = 0.22
end

function Props.crystalTree(parent: Instance, base: Vector3, height: number, rng: Random)
	local leaning = CFrame.Angles(
		rng:NextNumber(-0.18, 0.18),
		rng:NextNumber(0, 2 * math.pi),
		rng:NextNumber(-0.18, 0.18)
	)
	local trunk = CFrame.new(base) * leaning
	local packed = ModelKit.place("CrystalTree", trunk, height / 11)
	if packed then
		packed.Parent = parent
		return
	end
	Props.shard(parent, base, height, height * 0.11, leaning, Enum.Material.Marble, Build.bone)

	for index = 1, 3 do
		local azimuth = 2 * math.pi * index / 3 + rng:NextNumber(-0.25, 0.25)
		local radial = Vector3.new(math.cos(azimuth), 0, math.sin(azimuth))
		local rootTip = base + radial * height * 0.2 + Vector3.new(0, 0.18, 0)
		Build.stroke(
			parent,
			"Pale Root",
			base + Vector3.new(0, height * 0.15, 0),
			rootTip,
			height * 0.045,
			height * 0.05,
			Enum.Material.Marble,
			Build.ash
		)

		local branchStart =
			trunk:PointToWorldSpace(Vector3.new(0, height * rng:NextNumber(0.38, 0.7), 0))
		local branchEnd = branchStart
			+ radial * height * rng:NextNumber(0.21, 0.31)
			+ Vector3.new(0, height * 0.23, 0)
		Build.stroke(
			parent,
			"Porcelain Branch",
			branchStart,
			branchEnd,
			height * 0.043,
			height * 0.065,
			Enum.Material.Marble,
			Build.bone
		)
		local length = height * rng:NextNumber(0.21, 0.32)
		local width = height * 0.064
		local pose = CFrame.new(branchEnd) * CFrame.Angles(0.62, azimuth, 0.28)
		crystalLeaf(parent, pose, length, width, index ~= 2)
		iceTip(parent, pose, length, width)
	end
	local crownPose = trunk * CFrame.new(0, height * 0.83, 0)
	crystalLeaf(parent, crownPose, height * 0.22, height * 0.055, true)
	iceTip(parent, crownPose, height * 0.22, height * 0.055)
end

function Props.lantern(parent: Instance, base: Vector3, accent: Color3, lit: boolean?)
	local frame = CFrame.new(base)
	local spread = math.max(accent.R, accent.G, accent.B) - math.min(accent.R, accent.G, accent.B)
	local glow = if spread < 0.14 then Color3.fromRGB(255, 218, 157) else accent
	local packed = ModelKit.place("Lantern", frame)
	if packed then
		ModelKit.tint(packed, glow, accent)
		if lit then
			local mount =
				Build.anchor(packed, "Lamp Socket", Vector3.one, frame * CFrame.new(0, 3, 0))
			Build.pointLight(mount, glow, 21, 1.7)
		end
		packed.Parent = parent
		return
	end
	Build.part(
		parent,
		"Lantern Foot",
		Vector3.new(1.7, 0.38, 1.7),
		frame * CFrame.new(0, 0.19, 0),
		Enum.Material.Basalt,
		Build.black
	)
	Build.part(
		parent,
		"Lantern Stem",
		Vector3.new(0.52, 2.24, 0.52),
		frame * CFrame.new(0, 1.4, 0),
		Enum.Material.Metal,
		Build.ash
	)
	Build.part(
		parent,
		"Lantern Seat",
		Vector3.new(1.28, 0.24, 1.28),
		frame * CFrame.new(0, 2.46, 0),
		Enum.Material.Slate,
		Build.black
	)
	local glass = Build.part(
		parent,
		"Lantern Core",
		Vector3.new(0.78, 0.92, 0.78),
		frame * CFrame.new(0, 3, 0),
		Enum.Material.Neon,
		glow
	)
	CollectionService:AddTag(glass, "FxLantern")
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			"Lantern Cage",
			Vector3.new(0.12, 1.15, 0.12),
			frame * CFrame.new(side * 0.48, 3, side * 0.48),
			Enum.Material.Metal,
			Build.slate
		)
	end
	Build.part(
		parent,
		"Lantern Cap",
		Vector3.new(1.27, 0.29, 1.27),
		frame * CFrame.new(0, 3.57, 0),
		Enum.Material.Basalt,
		Build.black
	)
	Build.part(
		parent,
		"Lantern Finial",
		Vector3.new(0.31, 0.4, 0.31),
		frame * CFrame.new(0, 3.8, 0) * CFrame.Angles(0, math.pi / 4, 0),
		Enum.Material.Metal,
		Build.ash
	)

	if lit then
		Build.pointLight(glass, glow, 23, 2.15)
	end
end

function Props.pier(
	parent: Instance,
	frame: CFrame,
	height: number,
	width: number,
	broken: boolean?
)
	Build.part(
		parent,
		"Pier Footing",
		Vector3.new(width * 1.48, 0.55, width * 1.52),
		frame * CFrame.new(0, 0.275, 0),
		Enum.Material.Basalt,
		Build.black
	)
	Build.part(
		parent,
		"Pier Base",
		Vector3.new(width * 1.2, 0.52, width * 1.22),
		frame * CFrame.new(0, 0.81, 0),
		Enum.Material.Slate,
		Build.slate
	)
	Build.part(
		parent,
		"Pier Shaft",
		Vector3.new(width, height - 1, width),
		frame * CFrame.new(0, height / 2 + 0.5, 0),
		Enum.Material.Slate,
		Build.slate
	)
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			"Chiselled Flute",
			Vector3.new(width * 0.13, height - 1.5, 0.055),
			frame * CFrame.new(side * width * 0.29, height / 2 + 0.5, -width / 2 - 0.02),
			Enum.Material.Basalt,
			Build.black
		)
	end
	if broken then
		Build.wedge(
			parent,
			"Fractured Capital",
			Vector3.new(width, width * 0.66, width),
			frame * CFrame.new(0, height + width * 0.33, 0),
			Enum.Material.Basalt,
			Build.ash
		)
	else
		Build.part(
			parent,
			"Pier Capital",
			Vector3.new(width * 1.35, 0.6, width * 1.35),
			frame * CFrame.new(0, height, 0),
			Enum.Material.Basalt,
			Build.ash
		)
	end
end

function Props.arch(
	parent: Instance,
	frame: CFrame,
	span: number,
	spring: number,
	size: number,
	accent: Color3?
)
	for _, side in { -1, 1 } do
		Props.pier(parent, frame * CFrame.new(side * span, 0, 0), spring, size)
	end
	for index = 0, 10 do
		local angle = math.pi * (index + 0.5) / 11
		local block = frame
			* CFrame.new(math.cos(angle) * span, spring + math.sin(angle) * span * 0.68, 0)
			* CFrame.Angles(0, 0, angle - math.pi / 2)
		Build.part(
			parent,
			"Voussoir",
			Vector3.new(span * 0.29, size, size * 1.1),
			block,
			Enum.Material.Slate,
			if index % 3 == 0 then Build.ash else Build.slate
		)
		if accent then
			Build.part(
				parent,
				"Arch Inlay",
				Vector3.new(span * 0.18, 0.18, 0.11),
				block * CFrame.new(0, 0.25, -size * 0.57),
				Enum.Material.Neon,
				accent
			)
		end
	end
end

function Props.fence(parent: Instance, from: Vector3, to: Vector3)
	for _, height in { 0.98, 2.25 } do
		local offset = Vector3.new(0, height, 0)
		Build.stroke(
			parent,
			"Iron Rail",
			from + offset,
			to + offset,
			0.23,
			0.24,
			Enum.Material.Metal,
			Build.slate
		)
	end
	local count = math.ceil((to - from).Magnitude / 5)
	for index = 0, count do
		local base = CFrame.new(from:Lerp(to, index / count))
		Build.part(
			parent,
			"Iron Picket",
			Vector3.new(0.25, 2.7, 0.25),
			base * CFrame.new(0, 1.35, 0),
			Enum.Material.Metal,
			Build.ash
		)
		Build.part(
			parent,
			"Rail Finial",
			Vector3.new(0.39, 0.39, 0.39),
			base * CFrame.new(0, 2.75, 0) * CFrame.Angles(0, 0, math.pi / 4),
			Enum.Material.Metal,
			Build.ash
		)
	end
end

return Props
