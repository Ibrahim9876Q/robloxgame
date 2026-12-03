--!strict

local Build = require(script.Parent.Build)
local Effects = require(script.Parent.EndgameEffects)
local Props = require(script.Parent.Props)

local AstralScenery = {}
local STAR = Color3.fromRGB(219, 251, 255)
local ICE = Color3.fromRGB(126, 224, 255)
local NIGHT = Color3.fromRGB(43, 57, 83)
local BRIDGE_ALPHA = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.22),
	NumberSequenceKeypoint.new(0.46, 0.58),
	NumberSequenceKeypoint.new(1, 0.22),
})
local STAR_ALPHA = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.16),
	NumberSequenceKeypoint.new(0.56, 0.55),
	NumberSequenceKeypoint.new(1, 0.18),
})

type Islet = { offset: Vector3, radius: number }

local ISLETS: { Islet } = {
	{ offset = Vector3.new(-62, 0, 13), radius = 9.8 },
	{ offset = Vector3.new(19, 0, 65), radius = 10.1 },
	{ offset = Vector3.new(-27, 0, -66), radius = 9.1 },
}

local function bridge(
	parent: Instance,
	ambience: Folder,
	from: Vector3,
	to: Vector3,
	accent: Color3
)
	local length = (to - from).Magnitude
	local frame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	local plate = Build.part(
		parent,
		"Astral Light Bridge",
		Vector3.new(7.4, 0.46, length),
		frame * CFrame.new(0, -0.23, 0),
		Enum.Material.Glass,
		ICE,
		true
	)
	plate.Transparency = 0.31
	for _, side in { -1, 1 } do
		local railPose = frame * CFrame.new(side * 3.72, 0.61, 0)
		local rail = Build.part(
			parent,
			"Astral Bridge Glass Rail",
			Vector3.new(0.23, 1.3, length),
			railPose,
			Enum.Material.Glass,
			accent,
			true
		)
		rail.Transparency = 0.71
		Build.part(
			parent,
			"Shining Bridge Edge",
			Vector3.new(0.26, 0.17, length + 0.24),
			frame * CFrame.new(side * 3.65, 0.03, 0),
			Enum.Material.Neon,
			STAR
		)
	end
	local mount = Build.anchor(ambience, "Astral Bridge Light Mount", Vector3.one, frame)
	local color = ColorSequence.new(accent, STAR)
	for _, side in { -1, 1 } do
		local first = Effects.point(mount, CFrame.new(side * 2.62, 0.08, length * 0.48))
		local last = Effects.point(mount, CFrame.new(side * 2.62, 0.08, -length * 0.48))
		Effects.beam(mount, "Astral Bridge Light", first, last, color, 1.25, 0.7, BRIDGE_ALPHA)
	end
end

local function crystalShard(
	parent: Instance,
	base: Vector3,
	height: number,
	width: number,
	tilt: CFrame,
	accent: Color3
)
	Props.shard(parent, base, height, width, tilt, Enum.Material.Glacier, ICE:Lerp(accent, 0.49))
	local tip = CFrame.new(base) * tilt * CFrame.new(0, height * 0.77, width * 0.2)
	Props.shard(
		parent,
		tip.Position,
		height * 0.24,
		width * 0.38,
		tip.Rotation,
		Enum.Material.Neon,
		accent
	)
end

local function satellite(
	parent: Instance,
	top: Vector3,
	radius: number,
	accent: Color3,
	rng: Random
)
	local model = Build.model(parent, "Astral Satellite Islet", Enum.ModelStreamingMode.Atomic)
	Build.disc(
		model,
		"Satellite Landing",
		top - Vector3.yAxis * 0.65,
		radius,
		1.3,
		Enum.Material.Slate,
		Build.slate,
		true
	)
	Build.disc(
		model,
		"Satellite Lower Slab",
		top - Vector3.yAxis * 2.5,
		radius * 0.82,
		2.5,
		Enum.Material.Basalt,
		NIGHT,
		true
	)
	Build.ring(
		model,
		"Satellite Landing Seal",
		top + Vector3.yAxis * 0.11,
		radius * 0.8,
		14,
		0.37,
		0.16,
		Enum.Material.Neon,
		accent
	)
	Build.ring(
		model,
		"Satellite Seal Engraving",
		top + Vector3.yAxis * 0.12,
		radius * 0.68,
		6,
		0.15,
		0.1,
		Enum.Material.Metal,
		Build.ash,
		math.pi / 6
	)
	for index = 0, 6 do
		local angle = index * 2 * math.pi / 7
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local keystone = top + radial * radius * 0.6 - Vector3.yAxis * 2.1
		local rockSize = Vector3.new(4.15, rng:NextNumber(7, 11), 4.3)
		Build.wedge(
			model,
			"Suspended Island Facet",
			rockSize,
			CFrame.new(keystone - Vector3.yAxis * 3) * CFrame.Angles(0.35, angle, math.pi),
			Enum.Material.Basalt,
			NIGHT
		)
		local fleck = keystone + radial * 1.65
		Props.shard(
			model,
			fleck,
			rng:NextNumber(3.2, 5.7),
			0.48,
			CFrame.Angles(math.pi + 0.29, angle, 0.33),
			Enum.Material.Neon,
			accent
		)
	end

	for index = 0, 4 do
		local angle = index * 2 * math.pi / 5
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		crystalShard(
			model,
			top + radial * (if index == 0 then 0 else 1.78),
			rng:NextNumber(2.8, 5.3),
			0.72,
			CFrame.Angles(0.35, angle, 0.26),
			accent
		)
	end
	Props.lantern(model, top + Vector3.new(3.7, 0, -2), accent, true)
end

local function orbitCluster(
	parent: Instance,
	center: Vector3,
	index: number,
	accent: Color3,
	rng: Random
)
	local angle = (index + 0.35) * 2 * math.pi / 11
	local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local position = center
		+ radial * (if index % 2 == 0 then 53 else 67)
		+ Vector3.yAxis * rng:NextNumber(9.4, 20.7)
	local cluster =
		Build.model(parent, "Astral Orbit Crystal Cluster", Enum.ModelStreamingMode.Default)
	cluster:SetAttribute("DriftPhase", index * 1.27)
	cluster:SetAttribute("DriftSpin", if index % 2 == 0 then 0.13 else -0.11)
	cluster:SetAttribute("DriftBob", rng:NextNumber(1.4, 2.5))
	cluster:SetAttribute("DriftRadius", 224)
	cluster:SetAttribute("DriftOrbitCenter", center)
	cluster:SetAttribute("DriftOrbitRate", if index % 2 == 0 then 0.072 else -0.047)
	local pivot = Build.anchor(cluster, "Orbit Pivot", Vector3.one, CFrame.new(position))
	cluster.PrimaryPart = pivot

	local pieceCount = if index % 3 == 0 then 5 else 3
	for piece = 1, pieceCount do
		local spin = piece * 1.82 + angle
		local out = Vector3.new(math.cos(spin), 0, math.sin(spin))
		local base = position + out * (if piece == 1 then 0.22 else rng:NextNumber(0.6, 2.2))
		local tilt = CFrame.Angles(if piece % 3 == 0 then 2.8 else 0.42, spin, 0.48)
		crystalShard(
			cluster,
			base,
			rng:NextNumber(2.6, 6.2),
			rng:NextNumber(0.72, 1.18),
			tilt,
			accent
		)
	end
	if index % 4 == 0 then
		Build.pointLight(pivot, accent, 13, 0.83)
	end
end

local function star(parent: Instance, position: Vector3, size: number, tint: Color3): Part
	local point = Build.part(
		parent,
		"Astral Star Point",
		Vector3.one * size,
		CFrame.new(position),
		Enum.Material.Neon,
		tint
	)
	point.Shape = Enum.PartType.Ball
	return point
end

local function constellation(
	parent: Instance,
	center: Vector3,
	points: { Vector3 },
	edges: { { number } },
	accent: Color3
)
	local attachments: { Attachment } = {}
	for index, localPoint in points do
		local point = star(
			parent,
			center + localPoint,
			if index == 1 then 1.2 else 0.69,
			if index % 3 == 0 then accent else STAR
		)
		attachments[index] = Effects.point(point, CFrame.new())
	end
	for _, edge in edges do
		Effects.beam(
			parent,
			"Astral Constellation Line",
			attachments[edge[1]],
			attachments[edge[2]],
			ColorSequence.new(STAR, accent),
			0.19,
			0.13,
			STAR_ALPHA
		)
	end
end

local function starfield(parent: Instance, center: Vector3, accent: Color3, rng: Random)
	for index = 0, 3 do
		local angle = (index + 0.45) * math.pi / 2
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		Effects.motes(parent, center + radial * 43 - Vector3.yAxis * rng:NextNumber(26, 37), {
			name = "Astral Underlight Stars",
			color = accent,
			size = Vector3.new(38, 15, 33),
			rate = 1.9,
			speed = NumberRange.new(0.44, 1.47),
			lifetime = NumberRange.new(7, 11),
			radius = 195,
			scale = 0.72,
		})
	end

	for index = 0, 20 do
		local angle = index * 2 * math.pi / 21
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local point = center
			+ radial * rng:NextNumber(32, 52)
			- Vector3.yAxis * rng:NextNumber(16, 44)
		star(parent, point, rng:NextNumber(0.19, 0.48), if index % 4 == 0 then accent else STAR)
	end

	constellation(parent, center, {
		Vector3.new(-53, 36, -19),
		Vector3.new(-39, 43, -14),
		Vector3.new(-29, 31, -23),
		Vector3.new(-16, 44, -22),
		Vector3.new(-4, 38, -32),
		Vector3.new(7, 45, -43),
	}, { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 } }, accent)
	constellation(parent, center, {
		Vector3.new(28, 38, 19),
		Vector3.new(41, 48, 25),
		Vector3.new(51, 35, 18),
		Vector3.new(40, 30, 9),
		Vector3.new(58, 29, -3),
		Vector3.new(71, 33, -14),
	}, { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, { 3, 5 }, { 5, 6 } }, accent)
	constellation(parent, center, {
		Vector3.new(-37, 27, 42),
		Vector3.new(-19, 29, 54),
		Vector3.new(-6, 38, 47),
		Vector3.new(-15, 47, 40),
		Vector3.new(-30, 39, 36),
	}, { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 1 } }, accent)
end

function AstralScenery.build(parent: Folder, atmosphere: Model, center: Vector3, accent: Color3)
	local rng = Random.new(30205)
	local effects = Build.folder(atmosphere, "Astral Starfield Effects")
	local vista = Build.folder(parent, "Astral Satellite Vistas")
	local bridgeTop = center - Vector3.yAxis * 0.21
	for _, islet in ISLETS do
		local target = bridgeTop + islet.offset
		local radial = islet.offset.Unit
		local edgeDistance = 36.5 / math.max(math.abs(radial.X), math.abs(radial.Z))
		local from = bridgeTop + radial * (edgeDistance - 0.61)
		local to = target - radial * (islet.radius - 0.58)
		satellite(vista, target, islet.radius, accent, rng)
		bridge(vista, effects, from, to, accent)
	end
	for index = 0, 10 do
		orbitCluster(effects, center, index, accent, rng)
	end
	starfield(effects, center, accent, rng)
end

return AstralScenery
