--!strict

local Cosmos = require(script.Parent.Parent.Cosmos)
local Fx = require(script.Parent.Parent.Primitives)
local Geometry = require(script.Parent.Parent.Geometry)
local Islands = require(script.Parent.Islands)
local Meshes = require(script.Parent.Meshes)
local Palette = require(script.Parent.Palette)
local Sprites = require(script.Parent.Sprites)

local Life = {}
local TURN = math.pi * 2
local RANGE = 250
local TYPES = { "Crystal", "Lantern", "Ring", "Rune", "Diamond", "Planet" }

type Floater = {
	model: Model,
	position: Vector3,
	phase: number,
	period: number,
	extra: boolean,
	shown: boolean,
}
type Ribbon = { bead: BasePart, trail: Trail?, phase: number, shown: boolean }
type Petal = { part: BasePart, position: Vector3, phase: number, fall: number, shown: boolean }
export type Scene = {
	root: Folder,
	center: Vector3,
	floats: { Floater },
	ribbons: { Ribbon },
	petals: { Petal },
	helix: { Attachment },
	helixOrigin: Vector3,
	orbit: number,
}

local function ornament(
	parent: Model,
	name: string,
	size: Vector3,
	frame: CFrame,
	color: Color3,
	alpha: number
): Part
	local part = Fx.part(name, size, frame, color, alpha)
	part.Parent = parent
	return part
end

local function buildShape(parent: Model, frame: CFrame, kind: string, a: Color3, b: Color3)
	if Meshes.ornament(parent, kind, frame, a, b) then
		return
	end
	if kind == "Crystal" then
		local pose = frame * CFrame.Angles(0.1, 0.45, 0.26)
		ornament(parent, "Crystal Body", Vector3.new(0.99, 1.07, 0.99), pose, a, 0.13)
		for _, side in { -1, 1 } do
			local tip = ornament(
				parent,
				"Facet",
				Vector3.new(0.99, 0.82, 0.99),
				pose
					* CFrame.new(0, side * 0.94, 0)
					* CFrame.Angles(if side < 0 then math.pi else 0, 0, 0),
				if side > 0 then a else b,
				0.2
			)
			tip.Shape = Enum.PartType.Wedge
		end
	elseif kind == "Lantern" then
		local globe = Cosmos.orb(parent, "Lamp", frame, 1.25, a, 0.12)
		globe.Size = Vector3.new(1.16, 1.55, 1.16)
		for _, side in { -1, 1 } do
			ornament(
				parent,
				"Cap",
				Vector3.new(1.19, 0.16, 1.19),
				frame * CFrame.new(0, side * 0.72, 0),
				b,
				0.15
			)
		end
	elseif kind == "Ring" or kind == "Planet" then
		local planet = kind == "Planet"
		local center = Cosmos.orb(
			parent,
			"Core",
			frame,
			if planet then 1.85 else 0.49,
			a,
			if planet then 0.14 else 0.09
		)
		local ring = Geometry.circle(
			center,
			ColorSequence.new(b, a),
			4,
			1,
			if planet then 0.19 else 0.13,
			0.7
		)
		Geometry.resize(ring, if planet then 1.63 else 1.02, 0, CFrame.Angles(0.36, 0, 0.26))
	elseif kind == "Rune" then
		for _, side in { -1, 1 } do
			ornament(
				parent,
				"Rune Arm",
				Vector3.new(0.12, 1.33, 0.14),
				frame * CFrame.new(side * 0.27, 0.08, 0) * CFrame.Angles(0, 0, side * 0.52),
				a,
				0.13
			)
		end
		ornament(
			parent,
			"Rune Crossbar",
			Vector3.new(0.91, 0.12, 0.14),
			frame * CFrame.new(0, -0.32, 0),
			b,
			0.16
		)
	else
		ornament(
			parent,
			"Diamond",
			Vector3.one * 0.92,
			frame * CFrame.Angles(0.66, 0.53, 0.78),
			a,
			0.15
		)
	end
end

local function seedOf(id: string): number
	local seed = 11
	for index = 1, #id do
		seed = (seed * 31 + string.byte(id, index)) % 65521
	end
	return seed
end

local function circlePoint(angle: number, radius: number, height: number): Vector3
	return Vector3.new(math.cos(angle) * radius, height, math.sin(angle) * radius)
end

local function volume(root: Folder, name: string, center: Vector3, size: Vector3): Part
	local carrier = Fx.pivot(name, CFrame.new(center), root)
	carrier.Size = size
	return carrier
end

function Life.build(parent: Instance, island: Islands.Island): Scene
	local root = Instance.new("Folder")
	root.Name = island.id
	local center, radius = island.center, island.radius
	local blossom = island.id == "pale_hollow"
		or string.find(string.lower(island.theme), "blossom", 1, true) ~= nil
	local a = island.accent
	local b = if blossom then island.accent2:Lerp(Palette.petal, 0.68) else island.accent2
	local gleam = if blossom then Palette.honey else a:Lerp(Fx.white, 0.39)
	local seed = seedOf(island.id)
	local random = Random.new(seed)
	local phase = random:NextNumber(0, TURN)
	local floats: { Floater } = {}
	local ribbons: { Ribbon } = {}
	local petals: { Petal } = {}
	local helix: { Attachment } = {}
	local count = math.clamp(math.floor(radius / 16), 5, 13)
	local arrival = if blossom then island.arrival else nil

	for index = 1, count do
		local radial = radius * (if index % 2 == 0 then 0.87 else 0.52)
		local angle = phase + (index - 1) * TURN / count
		local position = center + circlePoint(angle, radial, random:NextNumber(19, 37))
		if not blossom and index == 1 and island.arrival then
			position = island.arrival * Vector3.new(13, 13, -16)
		end
		local kind = TYPES[(index - 1 + seed) % #TYPES + 1]
		local model = Instance.new("Model")
		model.Name = kind
		local frame = CFrame.new(position)
		buildShape(model, frame, kind, if index % 2 == 0 then b else a, gleam)
		model.WorldPivot = frame
		model.Parent = root
		floats[index] = {
			model = model,
			position = position,
			phase = angle,
			period = random:NextNumber(6, 10),
			extra = index % 2 == 0,
			shown = true,
		}
	end

	local orbit = radius * 0.85
	for index = 1, 2 do
		local angle = phase + (index - 1) * math.pi
		local pose = CFrame.new(center + circlePoint(angle, orbit, 30))
		local color = if index == 1 then a else b
		local mesh = Meshes.part(
			"orbit_ribbon",
			root,
			"Ribbon Comet",
			pose,
			Vector3.new(1.4, 1.4, 3.1),
			color:Lerp(Fx.white, 0.25)
		)
		local bead: BasePart = mesh or Cosmos.orb(root, "Ribbon Comet", pose, 0.7, color, 1)
		local trail: Trail?
		if not mesh then
			local fallback = Cosmos.trail(bead, ColorSequence.new(color, b), 0.95, 1.55)
			fallback.Transparency = NumberSequence.new(0.29, 1)
			fallback.Enabled = false
			trail = fallback
		end
		bead.Transparency = 1
		ribbons[index] = { bead = bead, trail = trail, phase = angle, shown = false }
	end

	local columns = if radius >= 80 then 3 else 2
	for index = 1, columns do
		local angle = phase + index * TURN / columns
		local position = center + circlePoint(angle, radius * 0.57, 10)
		local drift = volume(root, "Firefly Meadow", position, Vector3.new(36, 10, 34))
		Sprites.make(drift, "Fireflies", ColorSequence.new(gleam, b), 2.6)
		if blossom then
			local canopy = volume(
				root,
				"Blossom Canopy",
				position + Vector3.yAxis * 14,
				Vector3.new(37, 7, 36)
			)
			Sprites.make(
				canopy,
				"Petals",
				ColorSequence.new(b, Palette.petal),
				if Sprites.usesPetalSheet then 2.8 else 0.7
			)
		end
	end

	if arrival then
		for _, side in { -1, 1 } do
			local position = arrival * Vector3.new(side * 14, 12, -23)
			local drift = volume(root, "Arrival Fireflies", position, Vector3.new(12, 8, 29))
			Sprites.make(drift, "Fireflies", ColorSequence.new(gleam, b), 2.4)
			local canopy =
				volume(root, "Arrival Petals", position + Vector3.yAxis * 9, Vector3.new(14, 5, 24))
			Sprites.make(
				canopy,
				"Petals",
				ColorSequence.new(b, Palette.petal),
				if Sprites.usesPetalSheet then 3.1 else 0.7
			)
		end
	end

	local helixOrigin = center + circlePoint(phase, radius * 0.69, 10)
	local column = Fx.pivot("Spiral Column", CFrame.new(helixOrigin), root)
	for index = 1, 3 do
		local knot = Fx.attach(column, circlePoint(index * 2, 4.2, (index - 1) * 4.7))
		Sprites.make(knot, "Spiral Motes", ColorSequence.new(a, b), 1.35)
		helix[index] = knot
	end
	Sprites.make(column, "Rising Wisps", ColorSequence.new(b, a), 2.2)

	-- Physical petals keep the blossom silhouette until the white flipbook sheet is uploaded.
	if blossom and not Sprites.usesPetalSheet then
		for index = 1, if arrival then 25 else 15 do
			local angle = random:NextNumber(0, TURN)
			local pos = center + circlePoint(angle, radius * random:NextNumber(0.38, 0.8), 9)
			if arrival and index > 15 then
				local side = if index % 2 == 0 then -1 else 1
				pos = arrival
					* Vector3.new(side * random:NextNumber(8, 20), 5, -random:NextNumber(8, 37))
			end
			local tint = b:Lerp(gleam, index % 3 * 0.12)
			local pose = CFrame.new(pos)
			local mesh = Meshes.part("petal", root, "Blossom Petal", pose, 0.26, tint)
			local part: BasePart = mesh or Cosmos.orb(root, "Blossom Petal", pose, 0.36, tint, 1)
			if not mesh then
				part.Size = Vector3.new(0.22, 0.08, 0.42)
			end
			part.Transparency = 1
			petals[index] = {
				part = part,
				position = pos,
				phase = angle,
				fall = random:NextNumber(9.5, 14.5),
				shown = false,
			}
		end
	end
	root.Parent = parent
	return {
		root = root,
		center = center,
		floats = floats,
		ribbons = ribbons,
		petals = petals,
		helix = helix,
		helixOrigin = helixOrigin,
		orbit = orbit,
	}
end

local function near(from: Vector3, to: Vector3): boolean
	local delta = from - to
	return delta:Dot(delta) <= RANGE * RANGE
end

function Life.step(scene: Scene, time: number, camera: Vector3, reduced: boolean)
	for _, item in scene.floats do
		local shown = near(camera, item.position) and not (reduced and item.extra)
		if shown ~= item.shown then
			item.shown = shown
			item.model.Parent = if shown then scene.root else nil
		end
		if shown then
			local wave = time * TURN / item.period + item.phase
			item.model:PivotTo(
				CFrame.new(item.position + Vector3.yAxis * (math.sin(wave) * 1.25))
					* CFrame.Angles(math.sin(wave) * 0.15, time * 0.28 + item.phase, 0.16)
			)
		end
	end
	for _, item in scene.ribbons do
		local angle = time * 0.15 + item.phase
		local position = scene.center
			+ circlePoint(angle, scene.orbit, 29 + 4.5 * math.sin(angle * 3))
		local shown = not reduced and near(camera, position)
		if shown then
			local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
			item.bead:PivotTo(CFrame.lookAlong(position, tangent))
		end
		if shown ~= item.shown then
			item.shown = shown
			item.bead.Transparency = if shown then 0.18 else 1
			local trail = item.trail
			if trail then
				trail.Enabled = shown
				if not shown then
					trail:Clear()
				end
			end
		end
	end
	if near(camera, scene.helixOrigin) then
		local angle = time * 0.9
		for index, knot in scene.helix do
			knot.Position = circlePoint(
				angle + index * 2.09,
				4.2,
				(index - 1) * 4.7 + math.sin(angle + index) * 1.5
			)
		end
	end
	for index, item in scene.petals do
		local shown = (not reduced or index % 2 == 1) and near(camera, item.position)
		if shown then
			local phase = (time / item.fall + item.phase) % 1
			local curl = time * 0.7 + item.phase
			local offset =
				Vector3.new(phase * 7 + math.sin(curl), (1 - phase) * 19, math.cos(curl) * 2)
			item.part:PivotTo(
				CFrame.new(item.position + offset) * CFrame.Angles(curl, curl * 1.7, curl * 0.4)
			)
			item.part.Transparency = 1 - math.sin(phase * math.pi) * 0.77
		elseif item.shown then
			item.part.Transparency = 1
		end
		item.shown = shown
	end
end

function Life.destroy(scene: Scene)
	-- Culled floaters may be unparented.
	for _, item in scene.floats do
		if not item.shown then
			item.model:Destroy()
		end
	end
	scene.root:Destroy()
end

return Life
