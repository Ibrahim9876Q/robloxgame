--!strict

local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Build)
local Effects = require(script.Parent.EndgameEffects)
local Props = require(script.Parent.Props)

local RiftScenery = {}
local DARK_CRYSTAL = Color3.fromRGB(32, 18, 40)
local DEEP_LIGHT = Color3.fromRGB(179, 47, 216)

local MAIN_FAULT = {
	Vector3.new(-59, 0, -329),
	Vector3.new(-46, 0, -336),
	Vector3.new(-34, 0, -341),
	Vector3.new(-22, 0, -342),
	Vector3.new(-7, 0, -337),
	Vector3.new(7, 0, -338),
	Vector3.new(20, 0, -332),
	Vector3.new(33, 0, -335),
	Vector3.new(45, 0, -331),
	Vector3.new(59, 0, -334),
}

local REAR_FAULT = {
	Vector3.new(-49, 0, -419),
	Vector3.new(-38, 0, -406),
	Vector3.new(-27, 0, -403),
	Vector3.new(-17, 0, -407),
	Vector3.new(-8, 0, -418),
}

local function fracture(parent: Instance, points: { Vector3 }, color: Color3, width: number)
	for index = 1, #points - 1 do
		Build.stroke(
			parent,
			"Obsidian Fracture",
			points[index],
			points[index + 1],
			width * 3.9,
			0.09,
			Enum.Material.Basalt,
			Build.black
		)
		local lift = Vector3.yAxis * 0.055
		Build.stroke(
			parent,
			"Magenta Fracture",
			points[index] + lift,
			points[index + 1] + lift,
			width,
			0.057,
			Enum.Material.Neon,
			color
		)
	end
end

local function fault(
	parent: Instance,
	effects: Folder,
	points: { Vector3 },
	width: number,
	accent: Color3,
	rng: Random
)
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local direction = (to - from).Unit
		local right = Vector3.new(-direction.Z, 0, direction.X)
		local midpoint = from:Lerp(to, 0.5)
		local cutWidth = width + (if index % 2 == 0 then 1.8 else 0)
		local cut = CFrame.lookAt(midpoint, to) - Vector3.yAxis * 52
		local length = (to - from).Magnitude
		-- Clear the island's deep rock as well as its cap. The existing causeway crosses this opening.
		Workspace.Terrain:FillBlock(cut, Vector3.new(cutWidth, 132, length + 7), Enum.Material.Air)

		for _, side in { -1, 1 } do
			local outward = right * side
			local lip = outward * (cutWidth * 0.5 - 1.55)
			local rockCenter = midpoint + lip - Vector3.yAxis * 12.8
			local cliffPose = CFrame.lookAt(rockCenter, rockCenter + direction)
				* CFrame.Angles(0, 0, side * 0.11)
			Build.wedge(
				parent,
				"Split Fault Face",
				Vector3.new(2.9, 25.6, length * 0.81),
				cliffPose,
				Enum.Material.Basalt,
				Build.charcoal
			)
			Build.part(
				parent,
				"Fault Lip",
				Vector3.new(1.27, 0.64, length * 0.94),
				CFrame.lookAt(
					midpoint + lip - Vector3.yAxis * 0.27,
					midpoint + lip - Vector3.yAxis * 0.27 + direction
				),
				Enum.Material.Slate,
				Build.black
			)
			local a = from + lip + Vector3.yAxis * 0.11
			local b = midpoint + lip - outward * rng:NextNumber(0.12, 0.42) + Vector3.yAxis * 0.13
			local c = to + lip + Vector3.yAxis * 0.12
			fracture(parent, { a, b, c }, accent, 0.25)

			local drop = b - Vector3.yAxis * rng:NextNumber(5.6, 9.4) - outward * 0.62
			local deep = drop
				- Vector3.yAxis * rng:NextNumber(9, 18)
				+ direction * rng:NextNumber(1.1, 3.5)
			Build.stroke(parent, "Shear Vein", b, drop, 0.34, 0.24, Enum.Material.Neon, accent)
			Build.stroke(
				parent,
				"Deep Shear Vein",
				drop,
				deep,
				0.22,
				0.17,
				Enum.Material.Neon,
				DEEP_LIGHT
			)
		end

		if index % 2 == 1 then
			Effects.motes(effects, midpoint - Vector3.yAxis * rng:NextNumber(4, 8), {
				name = "Rift Fracture Embers",
				size = Vector3.new(5.4, 3, 6),
				color = accent,
				rate = 2.8,
				speed = NumberRange.new(1.7, 4.7),
				lifetime = NumberRange.new(3.7, 6.4),
				radius = 115,
				scale = 0.44,
			})
		end
	end
end

local function chasmGuards(parent: Instance, accent: Color3)
	for _, side in { -1, 1 } do
		local frame = CFrame.new(side * 9.05, 1.3, -337)
		local panel = Build.part(
			parent,
			"Rift Crossing Guard",
			Vector3.new(0.47, 2.46, 17),
			frame,
			Enum.Material.Glass,
			Build.slate,
			true
		)
		panel.Transparency = 0.57
		Build.part(
			parent,
			"Rift Crossing Inlay",
			Vector3.new(0.23, 0.18, 16.3),
			frame * CFrame.new(0, 1.05, 0),
			Enum.Material.Neon,
			accent
		)
		for _, z in { -7.9, 0, 7.9 } do
			Build.part(
				parent,
				"Rift Crossing Post",
				Vector3.new(0.62, 2.65, 0.65),
				frame * CFrame.new(0, 0.04, z),
				Enum.Material.Basalt,
				Build.slate
			)
		end
	end
end

local function spikeCluster(
	parent: Instance,
	base: Vector3,
	scale: number,
	accent: Color3,
	rng: Random
)
	for index = 1, 4 do
		local angle = index * 1.73 + rng:NextNumber(-0.35, 0.35)
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local height = scale * (if index == 1 then 1 else rng:NextNumber(0.31, 0.63))
		local stem = base + radial * (if index == 1 then 0 else rng:NextNumber(1.1, 3.1))
		local tilt = CFrame.Angles(rng:NextNumber(-0.46, 0.46), angle, rng:NextNumber(-0.41, 0.41))
		local width = math.min(height * 0.2, 3.8)
		Props.shard(parent, stem, height, width, tilt, Enum.Material.Basalt, DARK_CRYSTAL)
		local tip = CFrame.new(stem) * tilt * CFrame.new(0, height * 0.81, width * 0.21)
		Props.shard(
			parent,
			tip.Position,
			height * 0.18,
			width * 0.33,
			tip.Rotation,
			Enum.Material.Neon,
			accent
		)
	end
end

local function debris(
	parent: Instance,
	position: Vector3,
	scale: number,
	phase: number,
	accent: Color3,
	rng: Random
)
	local model = Build.model(parent, "Rift Drifting Debris", Enum.ModelStreamingMode.Default)
	model:SetAttribute("DriftPhase", phase)
	model:SetAttribute("DriftSpin", if phase % 2 < 1 then 0.12 else -0.085)
	model:SetAttribute("DriftBob", rng:NextNumber(1.45, 2.9))
	model:SetAttribute("DriftRadius", 170)
	local pose = CFrame.new(position)
		* CFrame.Angles(rng:NextNumber(-0.5, 0.5), phase, rng:NextNumber(-0.5, 0.5))
	local core = Build.wedge(
		model,
		"Floating Scree",
		Vector3.new(4.8, 6.3, 4) * scale,
		pose,
		Enum.Material.Basalt,
		DARK_CRYSTAL
	)
	model.PrimaryPart = core
	Build.wedge(
		model,
		"Scree Shard",
		Vector3.new(3.6, 4.5, 3.2) * scale,
		pose * CFrame.new(1.5 * scale, 0.7 * scale, -1.05 * scale) * CFrame.Angles(0.26, 0.72, 0.36),
		Enum.Material.Slate,
		Build.charcoal
	)
	Build.stroke(
		model,
		"Scree Ember Seam",
		pose:PointToWorldSpace(Vector3.new(-1.8, -1.6, 2.02) * scale),
		pose:PointToWorldSpace(Vector3.new(1.5, 1.2, 2.02) * scale),
		0.2 * scale,
		0.12,
		Enum.Material.Neon,
		accent
	)
end

function RiftScenery.build(parent: Folder, atmosphere: Model, accent: Color3)
	local rng = Random.new(27135)
	local effects = Build.folder(atmosphere, "Rift Chasm Effects")
	local scenery = Build.folder(parent, "Shattered Chasm")
	fault(scenery, effects, MAIN_FAULT, 10.4, accent, rng)
	fault(scenery, effects, REAR_FAULT, 8.8, accent, rng)
	chasmGuards(scenery, accent)

	fracture(scenery, {
		Vector3.new(-8.3, 0.14, -339.6),
		Vector3.new(-4.1, 0.14, -337.8),
		Vector3.new(1.3, 0.14, -338.5),
		Vector3.new(7.9, 0.14, -334.5),
	}, accent, 0.22)
	fracture(scenery, {
		Vector3.new(-6.1, 0.14, -342.5),
		Vector3.new(-4.1, 0.14, -337.8),
		Vector3.new(-2.3, 0.14, -333.9),
	}, DEEP_LIGHT, 0.17)
	fracture(scenery, {
		Vector3.new(-13, 0.33, -381),
		Vector3.new(-4, 0.33, -377),
		Vector3.new(3.2, 0.33, -379),
		Vector3.new(9.3, 0.33, -374),
		Vector3.new(15.1, 0.33, -371),
	}, accent, 0.27)
	fracture(scenery, {
		Vector3.new(3.2, 0.33, -379),
		Vector3.new(4.75, 0.33, -382.4),
		Vector3.new(4.1, 0.33, -383.8),
	}, DEEP_LIGHT, 0.16)
	fracture(scenery, {
		Vector3.new(23, 0.13, -367.2),
		Vector3.new(27, 0.13, -363.9),
		Vector3.new(33, 0.13, -365.8),
		Vector3.new(37, 0.13, -368.3),
	}, accent, 0.23)

	for _, site in
		{
			Vector3.new(-40, 0.5, -388),
			Vector3.new(-47, -1, -379),
			Vector3.new(39, 0.5, -389),
			Vector3.new(46, -0.9, -398),
			Vector3.new(-42, 0.7, -354),
			Vector3.new(36, 0.7, -347),
			Vector3.new(-42, -0.3, -322),
			Vector3.new(36, -0.8, -321),
			Vector3.new(-18, -6, -365),
			Vector3.new(45, -5.7, -343),
		}
	do
		spikeCluster(scenery, site, rng:NextNumber(12, 22), accent, rng)
	end

	local center = Vector3.new(0, 0, -360)
	for index = 0, 19 do
		local angle = (index + 0.54) * 2 * math.pi / 20
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		-- Keep the first Astral stair and the northern approach clear in silhouette.
		if math.abs(radial.X) >= 0.29 and (radial.X <= 0 or math.abs(radial.Z) >= 0.31) then
			local position = center
				+ radial * rng:NextNumber(58, 72)
				+ Vector3.yAxis * rng:NextNumber(-23, 25)
			debris(effects, position, rng:NextNumber(0.61, 1.6), index * 1.85, accent, rng)
		end
	end
end

return RiftScenery
