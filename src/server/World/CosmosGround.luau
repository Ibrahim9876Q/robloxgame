--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Ground = {}

export type Island = {
	geometry: Model,
	frame: CFrame,
	accent: Color3,
	stone: Color3,
	material: Enum.Material,
	radius: number,
}

function Ground.ball(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	material: Enum.Material,
	color: Color3
): Part
	local part = Build.part(parent, name, size, frame, material, color)
	part.Shape = Enum.PartType.Ball
	return part
end

function Ground.at(island: Island, x: number, y: number, z: number): Vector3
	return island.frame:PointToWorldSpace(Vector3.new(x, y, z))
end

function Ground.field(
	ctx: Build.Context,
	island: Island,
	name: string,
	center: Vector3,
	size: Vector2
)
	local anchor = Build.anchor(
		ctx.fields,
		name,
		Vector3.new(size.X, 1, size.Y),
		CFrame.new(center - Vector3.yAxis * 0.5) * island.frame.Rotation
	)
	anchor:SetAttribute("FieldId", name)
end

function Ground.activityRing(island: Island, name: string, center: Vector3, radius: number)
	Build.ring(
		island.geometry,
		name,
		center + Vector3.yAxis * 0.08,
		radius,
		24,
		0.42,
		0.13,
		Enum.Material.Neon,
		island.accent
	)
end

function Ground.crystal(
	island: Island,
	position: Vector3,
	height: number,
	width: number,
	pose: CFrame
)
	Props.shard(
		island.geometry,
		position,
		height,
		width,
		pose,
		Enum.Material.Glacier,
		island.stone:Lerp(island.accent, 0.52)
	)
	Props.shard(
		island.geometry,
		position + pose.RightVector * (width * 0.38),
		height * 0.71,
		width * 0.23,
		pose * CFrame.Angles(0.04, 0, -0.12),
		Enum.Material.Neon,
		island.accent
	)
end

function Ground.crater(island: Island, center: Vector3, radius: number, rim: Color3)
	Build.disc(
		island.geometry,
		"Impact Basin",
		center - Vector3.yAxis * 0.035,
		radius,
		0.16,
		Enum.Material.Rock,
		island.stone:Lerp(Build.black, 0.46)
	)
	for index = 0, 11 do
		local angle = index * math.pi / 6
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local edge = center + radial * radius
		local height = radius * (0.22 + (index % 3) * 0.075)
		Build.wedge(
			island.geometry,
			"Upturned Ejecta",
			Vector3.new(radius * 0.61, height, radius * 0.46),
			CFrame.lookAt(
				edge + Vector3.yAxis * (height * 0.26),
				edge - radial + Vector3.yAxis * (height * 0.26)
			),
			Enum.Material.Rock,
			rim:Lerp(island.stone, (index % 4) * 0.16)
		)
	end
end

function Ground.pad(
	ctx: Build.Context,
	island: Island,
	name: string,
	center: Vector3,
	radius: number,
	color: Color3
): Part
	local top = center + Vector3.yAxis * 0.2
	Build.disc(
		island.geometry,
		name .. " Plinth",
		center + Vector3.yAxis * 0.09,
		radius + 1.25,
		0.22,
		Enum.Material.Metal,
		island.stone,
		true
	)
	Ground.activityRing(island, name .. " Rim", top, radius + 0.32)
	local anchor = Build.pad(ctx, name, top - Vector3.yAxis * 0.1, radius)
	local light = Build.disc(
		anchor,
		"Inset",
		top + Vector3.yAxis * 0.02,
		radius * 0.8,
		0.035,
		Enum.Material.Neon,
		color
	)
	light.Transparency = 0.68
	return anchor
end

local function underside(island: Island, rng: Random)
	local model = island.geometry
	local radius = island.radius
	local dark = island.stone:Lerp(Build.black, 0.65)
	Build.disc(
		model,
		"Exposed Bedrock",
		Ground.at(island, 0, -11, 0),
		radius * 0.84,
		10,
		Enum.Material.Rock,
		dark
	)
	Build.disc(
		model,
		"Lower Stratum",
		Ground.at(island, 0, -20, 0),
		radius * 0.57,
		11,
		Enum.Material.Basalt,
		dark
	)
	for index = 1, 15 do
		local angle = index * 2 * math.pi / 15 + rng:NextNumber(-0.08, 0.08)
		local edge = radius * rng:NextNumber(0.7, 0.83)
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = island.frame:PointToWorldSpace(radial * edge)
			- Vector3.yAxis * rng:NextNumber(9, 15)
		local rotation = CFrame.Angles(0, -angle, 0)
			* CFrame.Angles(math.pi, 0, rng:NextNumber(-0.4, 0.4))
		Build.wedge(
			model,
			"Broken Mantle",
			Vector3.new(rng:NextNumber(22, 35), rng:NextNumber(19, 39), 35),
			CFrame.new(base - Vector3.yAxis * 4) * rotation,
			Enum.Material.Rock,
			dark:Lerp(island.stone, rng:NextNumber(0.08, 0.52))
		)
		if index % 2 == 0 then
			Ground.crystal(
				island,
				base + island.frame:VectorToWorldSpace(radial) * 8,
				rng:NextNumber(17, 35),
				rng:NextNumber(3, 6),
				rotation
			)
		end
	end
end

local function debris(island: Island, rng: Random)
	local parent = Build.folder(island.geometry, "Orbit Debris")
	for index = 1, 7 do
		local angle = index * 2 * math.pi / 7 + rng:NextNumber(-0.18, 0.18)
		local radius = island.radius + rng:NextNumber(8, 17)
		local base = Ground.at(
			island,
			math.cos(angle) * radius,
			rng:NextNumber(-22, -9),
			math.sin(angle) * radius
		)
		local chunk = Build.model(parent, "Debris" .. index, Enum.ModelStreamingMode.Atomic)
		local rock = Build.wedge(
			chunk,
			"Rock",
			Vector3.new(7.5, 9, 8) * rng:NextNumber(0.52, 1.12),
			CFrame.new(base) * CFrame.Angles(angle, angle, -0.24),
			Enum.Material.Rock,
			island.stone
		)
		chunk.PrimaryPart = rock
		Build.part(
			chunk,
			"Vein",
			Vector3.new(0.2, 3.6, 0.44),
			rock.CFrame * CFrame.new(rock.Size.X * 0.5, 0, 0.38) * CFrame.Angles(0.13, 0, 0),
			Enum.Material.Neon,
			island.accent
		)
		chunk:SetAttribute("OrbitCenter", island.frame.Position)
		chunk:SetAttribute("OrbitPhase", angle)
		CollectionService:AddTag(chunk, "FxOrbitDebris")
	end
end

local function plaza(island: Island, trees: Model, treeId: string)
	local parent = Build.folder(island.geometry, "Upgrade Court")
	local frame = island.frame
	local top = 0.16
	Build.part(
		parent,
		"Court Floor",
		Vector3.new(106, 0.6, 86),
		frame * CFrame.new(43, top - 0.3, 3),
		Enum.Material.Slate,
		island.stone:Lerp(Build.slate, 0.42),
		true
	)
	-- Grid 0,0 is by the entrance. Negative local Z runs into the court.
	Build.anchor(trees, treeId, Vector3.new(106, 1, 86), frame * CFrame.new(43, top - 0.5, 39))
	for _, x in { -9, 95 } do
		Build.stroke(
			parent,
			"Court Border",
			Ground.at(island, x, top + 0.055, 44),
			Ground.at(island, x, top + 0.055, -39),
			0.32,
			0.08,
			Enum.Material.Neon,
			island.accent
		)
		for _, z in { -35, 42 } do
			local base = Ground.at(island, x, top, z)
			Props.shard(
				parent,
				base,
				4.8,
				1.1,
				frame.Rotation,
				Enum.Material.Glacier,
				island.accent
			)
		end
	end
	Build.stroke(
		parent,
		"Court Border",
		Ground.at(island, -9, top + 0.055, -39),
		Ground.at(island, 95, top + 0.055, -39),
		0.32,
		0.08,
		Enum.Material.Neon,
		island.accent
	)
	Build.sign(
		parent,
		"Tree Court Sign",
		frame * CFrame.new(66, 3.3, 45) * CFrame.Angles(0, math.pi, 0),
		18,
		3.25,
		"Upgrade Tree",
		island.accent
	)
end

local function landing(island: Island, title: string)
	local parent = Build.folder(island.geometry, "Landing Court")
	local frame = island.frame
	local deck = Build.part(
		parent,
		"Arrival Pavement",
		Vector3.new(33, 0.6, island.radius - 50),
		frame * CFrame.new(0, -0.28, (island.radius + 48) / 2),
		Enum.Material.Slate,
		island.stone:Lerp(Build.ash, 0.35),
		true
	)
	deck.CastShadow = false
	for _, side in { -1, 1 } do
		local x = side * 14.5
		Build.stroke(
			parent,
			"Arrival Marker",
			Ground.at(island, x, 0.06, island.radius - 3),
			Ground.at(island, x, 0.06, 52),
			0.32,
			0.12,
			Enum.Material.Neon,
			island.accent
		)
		Props.lantern(parent, Ground.at(island, side * 17.2, 0, 63), island.accent, side == 1)
		Props.pier(parent, frame * CFrame.new(x, 0, 72), 9.4, 1.45)
		Ground.crystal(island, Ground.at(island, side * 23, 0, 69), 11.6, 2.6, frame.Rotation)
	end
	local sign = frame * CFrame.new(0, 10.6, 72) * CFrame.Angles(0, math.pi, 0)
	Build.sign(parent, "Arrival Sign", sign, 31, 4.25, title, island.accent)
end

function Ground.build(island: Island, trees: Model, treeId: string, title: string, seed: number)
	local rng = Random.new(seed)
	Build.disc(
		island.geometry,
		"Island Surface",
		Ground.at(island, 0, -4, 0),
		island.radius,
		8,
		island.material,
		island.stone,
		true
	)
	underside(island, rng)
	debris(island, rng)
	plaza(island, trees, treeId)
	landing(island, title)
end

return Ground
