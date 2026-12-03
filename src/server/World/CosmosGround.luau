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
		local size = Vector3.new(rng:NextNumber(22, 35), rng:NextNumber(19, 39), 35)
		local halfHeight = (
			math.abs(rotation.RightVector.Y) * size.X
			+ math.abs(rotation.UpVector.Y) * size.Y
			+ math.abs(rotation.LookVector.Y) * size.Z
		) * 0.5
		-- Tilted rock corners must stay below the traversable surface.
		local y = math.min(base.Y - 4, island.frame.Position.Y - halfHeight - 1.5)
		Build.wedge(
			model,
			"Broken Mantle",
			size,
			CFrame.new(base.X, y, base.Z) * rotation,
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
	local highOrbitAngles = { 0.03, -0.88, -2.45 }
	for index = 1, 7 + #highOrbitAngles do
		local high = if index > 7 then highOrbitAngles[index - 7] else nil
		local angle = high or (index * 2 * math.pi / 7 + rng:NextNumber(-0.18, 0.18))
		local radius = island.radius
			+ (if high then rng:NextNumber(9, 13) else rng:NextNumber(8, 17))
		local height = if high then rng:NextNumber(10, 28) else rng:NextNumber(-22, -9)
		local scale = if high then rng:NextNumber(1.22, 1.52) else rng:NextNumber(0.52, 1.12)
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
end

return Ground
