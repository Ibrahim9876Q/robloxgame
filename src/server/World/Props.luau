--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local ModelKit = require(script.Parent.ModelKit)

local Props = {}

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

function Props.lantern(parent: Instance, base: Vector3, accent: Color3, lit: boolean?)
	local frame = CFrame.new(base)
	local model = Instance.new("Model")
	model.Name = "Lantern"
	model.WorldPivot = frame
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("MapProp", true)
	local spread = math.max(accent.R, accent.G, accent.B) - math.min(accent.R, accent.G, accent.B)
	local glow = if spread < 0.14 then Color3.fromRGB(255, 206, 135) else accent
	local stone = Color3.fromRGB(99, 78, 87):Lerp(accent, 0.22)
	local paint = Color3.fromRGB(142, 68, 70):Lerp(accent, 0.32)
	local cap = CFrame.Angles(0, math.pi / 4, 0)
	Build.part(
		model,
		"Lantern Foot",
		Vector3.new(1.58, 0.38, 1.58),
		frame * CFrame.new(0, 0.16, 0) * cap,
		Enum.Material.Slate,
		stone
	)
	Build.part(
		model,
		"Lantern Post",
		Vector3.new(0.49, 2.24, 0.49),
		frame * CFrame.new(0, 1.38, 0),
		Enum.Material.Wood,
		paint
	)
	Build.part(
		model,
		"Lantern Seat",
		Vector3.new(1.35, 0.24, 1.35),
		frame * CFrame.new(0, 2.56, 0) * cap,
		Enum.Material.Slate,
		stone
	)
	local lamp = Build.part(
		model,
		"Lantern Glass",
		Vector3.new(0.78, 0.94, 0.78),
		frame * CFrame.new(0, 3.07, 0) * cap,
		Enum.Material.Neon,
		glow
	)
	CollectionService:AddTag(lamp, "FxLantern")
	for _, side in { -1, 1 } do
		Build.part(
			model,
			"Lantern Guard",
			Vector3.new(0.14, 1.07, 0.15),
			frame * CFrame.new(side * 0.50, 3.1, 0),
			Enum.Material.Metal,
			paint
		)
	end
	Build.wedge(
		model,
		"Lantern Hood",
		Vector3.new(1.67, 0.57, 1.44),
		frame * CFrame.new(0, 3.78, 0) * cap,
		Enum.Material.Wood,
		paint
	)
	if lit then
		Build.pointLight(lamp, glow, 21, 1.7)
	end
	model.Parent = parent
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
