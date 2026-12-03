--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local ModelKit = require(script.Parent.ModelKit)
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

function Ground.edgeRim(island: Island)
	-- Keep the glowing top just below the walking surface to reveal only the outer lip.
	local rim = Build.disc(
		island.geometry,
		"Arrival Edge Rim",
		island.frame.Position - Vector3.yAxis * 0.29,
		island.radius + 0.36,
		0.38,
		Enum.Material.Neon,
		island.accent:Lerp(island.stone, 0.44)
	)
	rim.Transparency = 0.16
end

function Ground.markArrival(island: Island)
	Ground.edgeRim(island)
	for _, side in { -1, 1 } do
		local line = Build.stroke(
			island.geometry,
			"Island Arrival Inlay",
			Ground.at(island, side * 4.4, 0.115, island.radius - 17),
			Ground.at(island, side * 8.2, 0.115, island.radius - 31),
			0.29,
			0.08,
			Enum.Material.Neon,
			island.accent:Lerp(island.stone, 0.45)
		)
		line.Transparency = 0.21
	end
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
		14,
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
	for index = 0, 4 do
		local angle = index * math.pi * 2 / 5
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

local function underside(island: Island, model: Model, rng: Random)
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
		radius * 0.68,
		11,
		Enum.Material.Basalt,
		dark
	)
	for index = 1, 5 do
		local angle = index * 2 * math.pi / 5 + rng:NextNumber(-0.08, 0.08)
		local edge = radius * rng:NextNumber(0.86, 0.96)
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = island.frame:PointToWorldSpace(radial * edge)
			- Vector3.yAxis * rng:NextNumber(9, 15)
		local rotation = CFrame.Angles(0, -angle, 0)
			* CFrame.Angles(math.pi, 0, rng:NextNumber(-0.4, 0.4))
		local size = Vector3.new(rng:NextNumber(22, 35), rng:NextNumber(19, 39), 35)
		local halfHeight = (
			math.abs(rotation.RightVector.Y) * size.X
			+ math.abs(rotation.UpVector.Y) * size.Y
			+ math.abs(rotation.LookVector.Y) * size.Z
		) * 0.5
		-- Tilted rock corners must stay below the traversable surface.
		local y = math.min(base.Y - 4, island.frame.Position.Y - halfHeight - 0.8)
		Build.wedge(
			model,
			"Broken Mantle",
			size,
			CFrame.new(base.X, y, base.Z) * rotation,
			Enum.Material.Rock,
			dark:Lerp(island.stone, rng:NextNumber(0.08, 0.52))
		)
	end
	local cluster =
		ModelKit.place("IslandUnderside", island.frame * CFrame.new(0, -17, 0), radius / 38)
	if cluster then
		cluster.Parent = model
	end
	Build.disc(
		model,
		"Exposed Luminous Stratum",
		Ground.at(island, 0, -15.95, 0),
		radius * 0.835,
		0.28,
		Enum.Material.Neon,
		island.accent
	)
end

local function debris(island: Island, rng: Random)
	local parent = Build.folder(island.geometry, "Orbit Debris")
	for index = 1, 2 do
		local angle = index * math.pi + rng:NextNumber(-0.18, 0.18)
		local radius = island.radius + rng:NextNumber(8, 17)
		local height = rng:NextNumber(-22, -9)
		local scale = rng:NextNumber(0.65, 1.28)
		local base = Ground.at(island, math.cos(angle) * radius, height, math.sin(angle) * radius)
		local chunk = Build.model(parent, "Debris" .. index, Enum.ModelStreamingMode.Atomic)
		local rock = Build.wedge(
			chunk,
			"Rock",
			Vector3.new(7.5, 9, 8) * scale,
			CFrame.new(base) * CFrame.Angles(angle, angle, -0.24),
			Enum.Material.Rock,
			island.stone
		)
		chunk.PrimaryPart = rock
		Build.part(
			chunk,
			"Vein",
			Vector3.new(0.24, 3.6, 0.44) * scale,
			rock.CFrame * CFrame.new(rock.Size.X * 0.5, 0, 0.38) * CFrame.Angles(0.13, 0, 0),
			Enum.Material.Neon,
			island.accent
		)
		chunk:SetAttribute("OrbitCenter", island.frame.Position)
		chunk:SetAttribute("OrbitPhase", angle)
		CollectionService:AddTag(chunk, "FxOrbitDebris")
	end
end

function Ground.build(island: Island, seed: number)
	local rng = Random.new(seed)
	local shell =
		Build.model(island.geometry, "Island Silhouette", Enum.ModelStreamingMode.Persistent)
	Build.disc(
		shell,
		"Island Surface",
		Ground.at(island, 0, -4, 0),
		island.radius,
		8,
		island.material,
		island.stone,
		true
	)
	underside(island, shell, rng)
	debris(island, rng)
end

return Ground
