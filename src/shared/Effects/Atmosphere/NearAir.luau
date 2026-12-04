--!strict

local Workspace = game:GetService("Workspace")

local Cosmos = require(script.Parent.Parent.Cosmos)
local Fx = require(script.Parent.Parent.Primitives)
local Islands = require(script.Parent.Islands)
local Meshes = require(script.Parent.Meshes)
local Palette = require(script.Parent.Palette)
local Sprites = require(script.Parent.Sprites)

local NearAir = {}
local CELL = 25
local RANGE = 86
local TURN = math.pi * 2
local CAST = Vector3.new(0, -46, 0)
local GLYPH_POSE = CFrame.Angles(0.2, 0, math.pi * 0.25)

type Patch = {
	root: Part,
	fireflies: ParticleEmitter,
	glyph: BasePart,
	lines: { Beam },
	drifter: BasePart,
	ribbon: BasePart?,
	trail: Trail?,
	ribbonShown: boolean,
	position: Vector3?,
	floor: number?,
	x: number?,
	z: number?,
	phase: number,
	accent: Color3?,
	secondary: Color3?,
}
type Lamp = { part: Part, light: PointLight }
export type Field = {
	root: Folder,
	patches: { Patch },
	lamps: { Lamp },
	island: Islands.Island?,
	params: RaycastParams,
	geometry: Instance?,
}

local function buildPatch(parent: Folder, hasRibbon: boolean): Patch
	local root = Fx.pivot("Firefly Patch", CFrame.identity, parent)
	root.Size = Vector3.new(15, 4, 15)
	local color = ColorSequence.new(Fx.white)
	local fireflies = Sprites.make(root, "Fireflies", color, 3.1, RANGE)
	fireflies.Size = NumberSequence.new(0.3, 0.21)
	fireflies.LightEmission = 0.9
	fireflies.Speed = NumberRange.new(0.85, 2.2)
	fireflies.SpreadAngle = Vector2.new(72, 72)

	local lines: { Beam } = {}
	local bakedGlyph = Meshes.part("rune", root, "Drifting Glyph", CFrame.identity, 0.59, Fx.white)
	local glyph: BasePart = bakedGlyph or Fx.pivot("Drifting Glyph", CFrame.identity, root)
	if not bakedGlyph then
		local top = Fx.attach(glyph, Vector3.new(0, 0.49, 0))
		local right = Fx.attach(glyph, Vector3.new(0.4, 0, 0))
		local bottom = Fx.attach(glyph, Vector3.new(0, -0.49, 0))
		local left = Fx.attach(glyph, Vector3.new(-0.4, 0, 0))
		lines = {
			Fx.beam(top, right, color, 0.055, 0.055),
			Fx.beam(right, bottom, color, 0.055, 0.055),
			Fx.beam(bottom, left, color, 0.055, 0.055),
			Fx.beam(left, top, color, 0.055, 0.055),
			Fx.beam(left, right, color, 0.035, 0.035),
		}
		for _, beam in lines do
			beam.Segments = 1
			beam.Brightness = 0.95
			beam.Transparency = NumberSequence.new(0.29)
		end
	end

	local drifter: BasePart = Meshes.part(
		"star",
		root,
		"Falling Glint",
		CFrame.identity,
		0.16,
		Fx.white
	) or Cosmos.orb(root, "Falling Glint", CFrame.identity, 0.32, Fx.white, 1)
	drifter.Transparency = 1
	local ribbon: BasePart?
	local trail: Trail?
	if hasRibbon then
		local bakedRibbon = Meshes.part(
			"orbit_ribbon",
			root,
			"Air Ribbon",
			CFrame.identity,
			Vector3.new(0.63, 0.72, 1.05),
			Fx.white
		)
		local carrier: BasePart = bakedRibbon
			or Cosmos.orb(root, "Air Ribbon", CFrame.identity, 0.27, Fx.white, 1)
		if not bakedRibbon then
			local fallback = Cosmos.trail(carrier, color, 0.43, 1.2)
			fallback.Transparency = NumberSequence.new(0.34, 1)
			fallback.Enabled = false
			trail = fallback
		end
		carrier.Transparency = 1
		ribbon = carrier
	end
	root.Parent = nil
	return {
		root = root,
		fireflies = fireflies,
		glyph = glyph,
		lines = lines,
		drifter = drifter,
		ribbon = ribbon,
		trail = trail,
		ribbonShown = false,
		phase = 0,
	}
end

function NearAir.build(parent: Instance): Field
	local root = Instance.new("Folder")
	root.Name = "Ground-Level Air"
	local patches: { Patch } = table.create(9)
	for index = 1, 9 do
		patches[index] = buildPatch(root, index % 3 == 1)
	end
	local lamps: { Lamp } = {}
	for index = 1, 2 do
		local part = Fx.pivot("District Fill", CFrame.identity, root)
		local light = Fx.light(part, Palette.honey, 31, 1.05)
		light.Enabled = false
		lamps[index] = { part = part, light = light }
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	root.Parent = parent
	return { root = root, patches = patches, lamps = lamps, params = params }
end

local function inRange(camera: Vector3, position: Vector3): boolean
	local delta = camera - position
	return delta:Dot(delta) <= RANGE * RANGE
end

local function disable(patch: Patch)
	if patch.root.Parent then
		patch.fireflies:Clear()
		if patch.trail then
			patch.trail.Enabled = false
			patch.trail:Clear()
		end
		if patch.ribbon then
			patch.ribbon.Transparency = 1
			patch.ribbonShown = false
		end
		patch.drifter.Transparency = 1
		patch.root.Parent = nil
	end
end

local function tint(patch: Patch, island: Islands.Island?, floor: number)
	local accent = if island then island.accent else Palette.floorAccents[floor]
	local secondary = if island then island.accent2 else accent:Lerp(Palette.honey, 0.45)
	if patch.accent == accent and patch.secondary == secondary then
		return
	end
	patch.accent, patch.secondary = accent, secondary
	patch.fireflies.Color = ColorSequence.new(secondary:Lerp(Fx.white, 0.28), accent)
	if patch.trail then
		patch.trail.Color = ColorSequence.new(secondary:Lerp(Fx.white, 0.2), accent)
	end
	if patch.ribbon then
		patch.ribbon.Color = accent:Lerp(Fx.white, 0.4)
	end
	local glyphTint = accent:Lerp(Fx.white, 0.4)
	patch.glyph.Color = glyphTint
	if #patch.lines > 0 then
		local glyphColors = ColorSequence.new(glyphTint, secondary)
		for _, beam in patch.lines do
			beam.Color = glyphColors
		end
	end
	local blossom = island and island.id == "pale_hollow"
	patch.drifter.Color = if blossom then Palette.petal else secondary:Lerp(Fx.white, 0.18)
	if patch.drifter:IsA("Part") then
		patch.drifter.Shape = if blossom or secondary.R > secondary.B
			then Enum.PartType.Ball
			else Enum.PartType.Wedge
		patch.drifter.Size = if blossom
			then Vector3.new(0.24, 0.1, 0.45)
			else Vector3.new(0.25, 0.23, 0.42)
	end
end

local function fill(
	field: Field,
	island: Islands.Island?,
	camera: Vector3?,
	floor: number,
	reduced: boolean
)
	local district = if floor > 1 then island else nil
	if district ~= field.island then
		field.island = district
		if district then
			local frame = district.arrival or CFrame.new(district.center)
			for i, lamp in field.lamps do
				lamp.part.Position = frame
					* Vector3.new(if i == 1 then -13 else 13, 7, if i == 1 then -8 else -24)
				lamp.light.Color = Palette.honey:Lerp(district.accent2, 0.24)
			end
		end
	end
	for i, lamp in field.lamps do
		local on = district ~= nil
			and camera ~= nil
			and inRange(camera, lamp.part.Position)
			and (not reduced or i == 1)
		if lamp.light.Enabled ~= on then
			lamp.light.Enabled = on
		end
	end
end

function NearAir.refresh(
	field: Field,
	geometry: Instance?,
	player: Vector3?,
	camera: Vector3?,
	floor: number,
	islands: { Islands.Island },
	island: Islands.Island?,
	reduced: boolean
)
	fill(field, island, camera, floor, reduced)
	if geometry ~= field.geometry then
		field.geometry = geometry
		field.params.FilterDescendantsInstances = if geometry
			then { geometry, Workspace.Terrain }
			else { Workspace.Terrain }
		for _, patch in field.patches do
			patch.position = nil
		end
	end
	if not player or not camera or not inRange(camera, player) then
		for _, patch in field.patches do
			disable(patch)
		end
		return
	end

	local centerX, centerZ = math.round(player.X / CELL), math.round(player.Z / CELL)
	for x = centerX - 1, centerX + 1 do
		for z = centerZ - 1, centerZ + 1 do
			-- Modulo indexing keeps overlapping cells in place while the grid moves.
			local patch = field.patches[(x % 3) * 3 + z % 3 + 1]
			if patch.x ~= x or patch.z ~= z or patch.floor ~= floor or not patch.position then
				disable(patch)
				patch.x, patch.z, patch.floor = x, z, floor
				local phase = (x * 1.69 + z * 1.29) % TURN
				local origin = Vector3.new(
					x * CELL + math.cos(phase) * 4.5,
					player.Y + 18,
					z * CELL + math.sin(phase) * 4.5
				)
				local hit = Workspace:Raycast(origin, CAST, field.params)
				patch.position = if hit and hit.Normal.Y > 0.52 then hit.Position else nil
				patch.phase = phase
			end
			local position = patch.position
			if position and inRange(camera, position) and (not reduced or (x + z) % 2 == 0) then
				tint(patch, Islands.at(islands, position + Vector3.yAxis * 2, island), floor)
				if not patch.root.Parent then
					patch.root.Position = position + Vector3.yAxis * 5.5
					patch.glyph:PivotTo(CFrame.new(position + Vector3.yAxis * 7))
					patch.root.Parent = field.root
				end
			else
				disable(patch)
			end
		end
	end
end

function NearAir.step(field: Field, time: number, camera: Vector3, reduced: boolean)
	for _, patch in field.patches do
		local ground = patch.position
		if not ground or not patch.root.Parent or not inRange(camera, ground) then
			continue
		end
		local phase = patch.phase
		local turn = time * 0.62 + phase
		local x, z = math.cos(turn), math.sin(turn)
		patch.glyph:PivotTo(
			CFrame.new(ground + Vector3.new(x * 2.7, 6.9 + math.sin(turn * 1.32) * 1.5, z * 2.7))
				* CFrame.Angles(0, turn * 0.7, 0)
				* GLYPH_POSE
		)
		local fall = (time * 0.18 + phase) % 1
		patch.drifter:PivotTo(
			CFrame.new(ground + Vector3.new(2.5 * z, 2.2 + (1 - fall) * 9, x * 2.7 - fall * 3))
				* CFrame.Angles(turn, turn * 1.2, turn * 0.75)
		)
		patch.drifter.Transparency = 1 - 0.83 * math.sin(fall * math.pi)
		local ribbon = patch.ribbon
		if not ribbon then
			continue
		end
		local ribbonOn = not reduced
		if ribbonOn then
			local a = time * 0.9 + phase
			local sine, cosine = math.sin(a), math.cos(a)
			local position = ground
				+ Vector3.new(cosine * 5.6, 7.1 + 2.2 * math.sin(a * 2), sine * 5.6)
			ribbon:PivotTo(CFrame.lookAlong(position, Vector3.new(-sine, 0, cosine)))
		end
		if patch.ribbonShown ~= ribbonOn then
			patch.ribbonShown = ribbonOn
			ribbon.Transparency = if ribbonOn then 0.21 else 1
			if patch.trail then
				patch.trail.Enabled = ribbonOn
				if not ribbonOn then
					patch.trail:Clear()
				end
			end
		end
	end
end

function NearAir.destroy(field: Field)
	for _, patch in field.patches do
		patch.root:Destroy()
	end
	field.root:Destroy()
end

return NearAir
