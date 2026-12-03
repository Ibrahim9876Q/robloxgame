--!strict

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local StateController = require(script.Parent.StateController)

local AtmosphereController = {}

local WHITE = Color3.new(1, 1, 1)
local DUST = Color3.fromRGB(214, 220, 238)
local FIREFLY = Color3.fromRGB(255, 232, 169)
local PALETTE_SIZE = 64
local PULSE_INTERVAL = 0.1
local ISLAND_LIGHT_TAG = "CosmosLightRig"
local ISLAND_LIGHT_DISTANCE = 300
local TINT_TWEEN = TweenInfo.new(1.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local MOTES_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

type Ribbon = {
	beam: Beam,
	phase: number,
	layer: number,
	first: number,
	last: number,
}
type Zone = {
	frame: CFrame,
	half: Vector3,
	tint: Color3,
	motes: ColorSequence,
}
type LocalEmitter = { emitter: ParticleEmitter, position: Vector3, rangeSquared: number }
type SceneryMotion = {
	model: Model,
	origin: CFrame,
	phase: number,
	parts: { BasePart },
	rangeSquared: number,
	bob: number,
	axis: Vector3,
	spin: number,
	orbitCenter: Vector3?,
	orbitRate: number,
}

type IslandRig = {
	center: Vector3,
	lights: { Light },
}

local function setRigEnabled(rig: IslandRig, enabled: boolean)
	for _, light in rig.lights do
		light.Enabled = enabled
	end
end

local function trackIslandLighting(
	world: Instance,
	connections: { RBXScriptConnection }
): (Vector3?) -> ()
	local rigs: { [Instance]: IslandRig } = {}
	local active: IslandRig? = nil

	local function add(instance: Instance)
		if not instance:IsA("Model") or not instance:IsDescendantOf(world) then
			return
		end
		local center = instance.PrimaryPart
		if not center then
			return
		end
		local lights: { Light } = {}
		for _, descendant in instance:GetDescendants() do
			if descendant:IsA("Light") then
				table.insert(lights, descendant)
			end
		end
		rigs[instance] = { center = center.Position, lights = lights }
	end

	table.insert(
		connections,
		CollectionService:GetInstanceAddedSignal(ISLAND_LIGHT_TAG):Connect(add)
	)
	table.insert(
		connections,
		CollectionService:GetInstanceRemovedSignal(ISLAND_LIGHT_TAG):Connect(function(instance)
			local rig = rigs[instance]
			if rig and active == rig then
				setRigEnabled(rig, false)
				active = nil
			end
			rigs[instance] = nil
		end)
	)
	for _, instance in CollectionService:GetTagged(ISLAND_LIGHT_TAG) do
		add(instance)
	end

	return function(position: Vector3?)
		local nearest: IslandRig? = nil
		if position then
			local distance = ISLAND_LIGHT_DISTANCE ^ 2
			for _, rig in rigs do
				local offset = rig.center - position
				local distanceSquared = offset:Dot(offset)
				if distanceSquared < distance then
					nearest, distance = rig, distanceSquared
				end
			end
		end
		if nearest ~= active then
			if active then
				setRigEnabled(active, false)
			end
			if nearest then
				setRigEnabled(nearest, true)
			end
			active = nearest
		end
	end
end

local function numberAttribute(model: Model, name: string, fallback: number): number
	local value = model:GetAttribute(name)
	return if typeof(value) == "number" then value else fallback
end

local function describeMotion(model: Model, phase: number): SceneryMotion
	local parts: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, child)
		end
	end
	local orbitCenter = model:GetAttribute("DriftOrbitCenter")
	local axis = model:GetAttribute("DriftAxis")
	return {
		model = model,
		origin = model:GetPivot(),
		phase = phase,
		parts = parts,
		rangeSquared = numberAttribute(model, "DriftRadius", 120) ^ 2,
		bob = numberAttribute(model, "DriftBob", 1.06),
		axis = if typeof(axis) == "Vector3" then axis else Vector3.yAxis,
		spin = numberAttribute(model, "DriftSpin", 0),
		orbitCenter = if typeof(orbitCenter) == "Vector3" then orbitCenter else nil,
		orbitRate = numberAttribute(model, "DriftOrbitRate", 0),
	}
end

local function moveScenery(motion: SceneryMotion, position: Vector3, clock: number)
	local pivot = motion.origin
	local orbit = motion.orbitCenter
	local offset = (orbit or pivot.Position) - position
	if offset:Dot(offset) > motion.rangeSquared then
		return
	end
	if orbit then
		pivot = (CFrame.Angles(0, clock * motion.orbitRate, 0) * (pivot - orbit)) + orbit
	end
	local t = clock * 0.46 + motion.phase
	local drift = if motion.bob == 0
		then Vector3.zero
		else Vector3.new(
			math.cos(t * 0.71) * 0.59,
			math.sin(t) * motion.bob,
			math.sin(t * 0.69) * 0.7
		)
	motion.model:PivotTo((pivot + drift) * CFrame.fromAxisAngle(motion.axis, clock * motion.spin))
end

local function auroraPalette(): { ColorSequence }
	local green = Color3.fromRGB(92, 255, 153)
	local teal = Color3.fromRGB(54, 223, 202)
	local violet = Color3.fromRGB(130, 117, 255)
	local pink = Color3.fromRGB(247, 125, 227)
	local cool = Color3.fromRGB(105, 195, 255)
	local palette: { ColorSequence } = table.create(PALETTE_SIZE)
	for index = 1, PALETTE_SIZE do
		local phase = index * 2 * math.pi / PALETTE_SIZE
		local drift = (math.sin(phase) + 1) * 0.5
		palette[index] = ColorSequence.new({
			ColorSequenceKeypoint.new(0, green:Lerp(teal, drift * 0.62)),
			ColorSequenceKeypoint.new(0.31, teal:Lerp(cool, (1 - drift) * 0.45)),
			ColorSequenceKeypoint.new(0.67, violet:Lerp(teal, drift * 0.31)),
			ColorSequenceKeypoint.new(1, pink:Lerp(violet, (1 - drift) * 0.56)),
		})
	end
	return palette
end

local function createMotes(): (Part, ParticleEmitter)
	local volume = Instance.new("Part")
	volume.Name = "Local Dust Volume"
	volume.Size = Vector3.new(32, 11, 32)
	volume.Transparency = 1
	volume.CanCollide = false
	volume.CanTouch = false
	volume.CanQuery = false
	volume.CastShadow = false
	volume.Anchored = true

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = MOTES_TEXTURE
	emitter.Enabled = false
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Color = ColorSequence.new(DUST, FIREFLY)
	emitter.Speed = NumberRange.new(0.18, 0.76)
	emitter.Acceleration = Vector3.new(0.08, 0.1, -0.07)
	emitter.Drag = 0.35
	emitter.SpreadAngle = Vector2.new(24, 24)
	emitter.Lifetime = NumberRange.new(3.8, 6.4)
	emitter.Rotation = NumberRange.new(-180, 180)
	emitter.RotSpeed = NumberRange.new(-18, 18)
	emitter.Rate = 7
	emitter.LightEmission = 0.6
	emitter.LightInfluence = 0.15
	emitter.LockedToPart = false
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.055),
		NumberSequenceKeypoint.new(0.4, 0.14),
		NumberSequenceKeypoint.new(1, 0.07),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.29, 0.38),
		NumberSequenceKeypoint.new(0.69, 0.57),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = volume
	volume.Parent = Workspace
	return volume, emitter
end

function AtmosphereController.init() end

function AtmosphereController.start()
	local world = Workspace:WaitForChild("World", 20)
	if not world then
		return
	end
	local zoneModel = world:WaitForChild("Zones", 15)
	local skyModel = world:WaitForChild("Atmosphere", 15)
	if not zoneModel or not skyModel then
		return
	end
	local crownInstance = skyModel:FindFirstChild("Essence Crown")
	local crown = if crownInstance and crownInstance:IsA("Model") then crownInstance else nil
	local crownOrigin = if crown then crown:GetPivot() else nil

	local regions: { Zone } = {}
	for _, definition in Config.Zones do
		local part = zoneModel:WaitForChild(definition.id, 5)
		if part and part:IsA("BasePart") then
			table.insert(regions, {
				frame = part.CFrame,
				half = part.Size * 0.5,
				tint = WHITE:Lerp(definition.accent, 0.16),
				motes = ColorSequence.new(DUST, FIREFLY:Lerp(definition.accent, 0.52)),
			})
		end
	end

	local ribbons: { Ribbon } = {}
	local backgroundBeams: { Beam } = {}
	local backgroundParticles: { ParticleEmitter } = {}
	local localEmitters: { LocalEmitter } = {}
	local movingScenery: { SceneryMotion } = {}
	for _, instance in skyModel:GetDescendants() do
		if instance:IsA("Beam") then
			local index = instance:GetAttribute("Ribbon")
			local layer = instance:GetAttribute("Layer")
			if typeof(index) == "number" and typeof(layer) == "number" then
				table.insert(ribbons, {
					beam = instance,
					phase = index * 0.64,
					layer = layer,
					first = instance.CurveSize0,
					last = instance.CurveSize1,
				})
			else
				table.insert(backgroundBeams, instance)
			end
		elseif instance:IsA("ParticleEmitter") then
			local radius = instance:GetAttribute("AmbientRadius")
			local carrier = instance.Parent
			if typeof(radius) == "number" and carrier and carrier:IsA("BasePart") then
				table.insert(
					localEmitters,
					{ emitter = instance, position = carrier.Position, rangeSquared = radius ^ 2 }
				)
			else
				table.insert(backgroundParticles, instance)
			end
		elseif instance:IsA("Model") then
			local phase = instance:GetAttribute("DriftPhase")
			if typeof(phase) == "number" then
				table.insert(movingScenery, describeMotion(instance, phase))
			end
		end
	end

	local tween: Tween? = nil
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Local Zone Tint"
	grade.Parent = Lighting
	local volume, emitter = createMotes()
	local neutralMotes = emitter.Color
	local palette = auroraPalette()
	local reduced = false
	local activeZone: Zone? = nil
	local root: BasePart? = nil

	local function setSceneryVisibility(visible: boolean)
		for _, motion in movingScenery do
			for _, part in motion.parts do
				part.LocalTransparencyModifier = if visible then 0 else 1
			end
		end
	end

	local function stopLocalEmitters()
		for _, entry in localEmitters do
			entry.emitter.Enabled = false
			entry.emitter:Clear()
		end
	end

	local function syncSettings()
		local state = StateController.get()
		local enabled = state ~= nil and state.data.settings.reducedEffects
		if reduced == enabled then
			return
		end
		reduced = enabled
		emitter.Rate = if reduced then 2 else 7
		for _, ribbon in ribbons do
			ribbon.beam.Enabled = not reduced or ribbon.layer == 1
		end
		for _, beam in backgroundBeams do
			beam.Enabled = not reduced
		end
		for _, particles in backgroundParticles do
			particles.Enabled = not reduced
			if reduced then
				particles:Clear()
			end
		end
		setSceneryVisibility(not reduced)
		if reduced then
			stopLocalEmitters()
		end
	end

	local function setZone(zone: Zone?)
		if activeZone == zone then
			return
		end
		activeZone = zone
		emitter.Color = if zone then zone.motes else neutralMotes
		if tween then
			tween:Destroy()
		end
		local nextTween = TweenService:Create(
			grade,
			TINT_TWEEN,
			{ TintColor = if zone then zone.tint else WHITE }
		)
		tween = nextTween
		nextTween:Play()
	end

	local function zoneAt(position: Vector3): Zone?
		for _, zone in regions do
			local point = zone.frame:PointToObjectSpace(position)
			if
				math.abs(point.X) <= zone.half.X
				and math.abs(point.Y) <= zone.half.Y
				and math.abs(point.Z) <= zone.half.Z
			then
				return zone
			end
		end
		return nil
	end

	local rootAdded: RBXScriptConnection? = nil
	local rootRemoving: RBXScriptConnection? = nil
	local function watchCharacter(character: Model?)
		if rootAdded then
			rootAdded:Disconnect()
			rootAdded = nil
		end
		if rootRemoving then
			rootRemoving:Disconnect()
			rootRemoving = nil
		end
		root = nil
		emitter.Enabled = false
		emitter:Clear()
		if character then
			local function track(child: Instance)
				if child.Name == "HumanoidRootPart" and child:IsA("BasePart") then
					root = child
				end
			end
			rootAdded = character.ChildAdded:Connect(track)
			rootRemoving = character.ChildRemoved:Connect(function(child)
				if child == root then
					root = nil
					emitter.Enabled = false
				end
			end)
			local existing = character:FindFirstChild("HumanoidRootPart")
			if existing then
				track(existing)
			end
		end
	end

	local player = Players.LocalPlayer
	local connections: { RBXScriptConnection } = {}
	local updateIslandLighting = trackIslandLighting(world, connections)
	table.insert(connections, player.CharacterAdded:Connect(watchCharacter))
	table.insert(
		connections,
		player.CharacterRemoving:Connect(function()
			watchCharacter(nil)
		end)
	)
	watchCharacter(player.Character)

	local settings = StateController.changed:Connect(syncSettings)
	syncSettings()

	local elapsed = 0
	local clock = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			elapsed += dt
			clock += dt
			if elapsed < PULSE_INTERVAL then
				return
			end
			elapsed %= PULSE_INTERVAL
			local position = if root then root.Position else nil
			local camera = Workspace.CurrentCamera
			updateIslandLighting(if camera then camera.CFrame.Position else position)
			if position then
				volume.Position = position + Vector3.new(0, 1.8, 0)
				if not emitter.Enabled then
					emitter.Enabled = true
				end
				setZone(zoneAt(position))
			else
				setZone(nil)
			end

			if not reduced then
				for _, entry in localEmitters do
					local offset = if position then entry.position - position else nil
					local nearby = offset ~= nil and offset:Dot(offset) <= entry.rangeSquared
					if entry.emitter.Enabled ~= nearby then
						entry.emitter.Enabled = nearby
					end
				end
				if position then
					if
						crown
						and crownOrigin
						and (crownOrigin.Position - position).Magnitude < 105
					then
						local lift = Vector3.yAxis * (math.sin(clock * 0.74) * 0.42)
						crown:PivotTo((crownOrigin + lift) * CFrame.Angles(0, clock * 0.26, 0))
					end
					for _, motion in movingScenery do
						moveScenery(motion, position, clock)
					end
				end
			end

			for _, ribbon in ribbons do
				if not reduced or ribbon.layer == 1 then
					local phase = clock * 0.24 + ribbon.phase
					local wave = if reduced then 0.36 else 1
					local beam = ribbon.beam
					beam.CurveSize0 = ribbon.first + math.sin(phase) * 27 * wave
					beam.CurveSize1 = ribbon.last + math.cos(phase * 0.87) * 33 * wave
					local index = (
						math.floor(clock * 1.15 + ribbon.phase * 7 + ribbon.layer * 4)
						% PALETTE_SIZE
					) + 1
					beam.Color = palette[index]
				end
			end
		end)
	)

	local function cleanup()
		updateIslandLighting(nil)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		settings:Disconnect()
		watchCharacter(nil)
		if tween then
			tween:Destroy()
		end
		for _, ribbon in ribbons do
			ribbon.beam.Enabled = true
			ribbon.beam.CurveSize0 = ribbon.first
			ribbon.beam.CurveSize1 = ribbon.last
		end
		for _, beam in backgroundBeams do
			beam.Enabled = true
		end
		for _, particles in backgroundParticles do
			particles.Enabled = true
		end
		stopLocalEmitters()
		setSceneryVisibility(true)
		for _, motion in movingScenery do
			motion.model:PivotTo(motion.origin)
		end
		if crown and crownOrigin then
			crown:PivotTo(crownOrigin)
		end
		volume:Destroy()
		grade:Destroy()
	end
	table.insert(connections, script.Destroying:Connect(cleanup))
	table.insert(connections, world.Destroying:Connect(cleanup))
end

return AtmosphereController
