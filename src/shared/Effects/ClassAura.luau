--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config)
local Types = require(script.Parent.Parent.Types)
local AuraFlames = require(script.Parent.AuraFlames)
local AuraSeal = require(script.Parent.AuraSeal)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local ClassAura = {}
local definitions: { [string]: Types.ClassDef } = {}
for _, def in Config.Classes do
	definitions[def.id] = def
end

type Tint = (tier: Types.EssenceTierDef) -> ()
type Animate = (time: number, scale: number) -> ()
type Mode = "full" | "layered" | "distant"

local function build(
	character: Model,
	classId: string,
	getPower: () -> number,
	mode: Mode
): () -> ()
	local root = character:FindFirstChild("HumanoidRootPart")
	if not RunService:IsClient() or not root or not root:IsA("BasePart") then
		return function() end
	end
	local def = definitions[classId] or Config.Classes[1]
	local id = def.id
	local player = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local footprint = root.Size.Y * 0.5
		+ (
			if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
				then humanoid.HipHeight
				else 2
		)
	local old = character:FindFirstChild("CosmosClassAura")
	if old then
		old:Destroy()
	end
	local pivot = Fx.pivot(
		"CosmosClassAura",
		CFrame.new(root.Position - Vector3.yAxis * footprint),
		character
	)
	local details = not Motion.isReduced() and mode ~= "distant"
	local spectacle = details and mode == "full"
	local tints: { Tint } = {}
	local animations: { Animate } = {}
	local rng = Random.new()
	local tier = Config.EssenceTiers[1]
	local function palette(base: Color3, edge: Color3, weight: number): ColorSequence
		return ColorSequence.new(base, edge:Lerp(tier.accent, weight * 0.29))
	end
	local function tintRing(ring: Geometry.Circle, base: Color3, edge: Color3)
		table.insert(tints, function()
			local colors = palette(base, edge, 0.38)
			for _, beam in ring.beams do
				beam.Color = colors
			end
		end)
	end
	local function ring(
		radius: number,
		height: number,
		speed: number,
		width: number,
		count: number,
		span: number,
		base: Color3,
		opacity: number
	)
		local shape = Geometry.circle(pivot, ColorSequence.new(base), count, span, width, opacity)
		tintRing(shape, base, def.secondary:Lerp(base, 0.72))
		table.insert(animations, function(t, s)
			shape.width = width * s
			Geometry.resize(shape, radius * s, t * speed, CFrame.new(0, height * s, 0))
		end)
	end
	local function seal(
		radius: number,
		height: number,
		rotation: number,
		color: Color3,
		vortex: boolean?
	)
		local animate, tint = AuraSeal.build(pivot, radius, height, rotation, color, vortex)
		table.insert(animations, animate)
		table.insert(tints, function()
			tint(tier.color, tier.accent)
		end)
	end
	local function particles(
		texture: string,
		base: Color3,
		origin: Vector3,
		rate: number,
		speed: number,
		size: number,
		life: number,
		down: boolean?
	): ParticleEmitter
		local socket = Fx.attach(pivot, origin)
		local emitter = Fx.particles(
			socket,
			texture,
			ColorSequence.new(base),
			rate,
			NumberRange.new(life * 0.65, life),
			NumberRange.new(speed * 0.48, speed),
			NumberSequence.new(size, 0)
		)
		emitter.SpreadAngle = Vector2.new(if down then 30 else 52, if down then 30 else 52)
		emitter.EmissionDirection = if down then Enum.NormalId.Bottom else Enum.NormalId.Top
		emitter.Acceleration = Vector3.yAxis * (if down then -4 else 2)
		local oldScale = -1
		table.insert(tints, function()
			emitter.Color = palette(base, def.secondary:Lerp(base, 0.52), 0.4)
		end)
		table.insert(animations, function(_, s)
			socket.Position = Vector3.new(
				origin.X * s,
				if origin.Y > 4 then origin.Y * s else origin.Y,
				origin.Z * s
			)
			if math.abs(oldScale - s) > 0.025 then
				oldScale = s
				emitter.Size = NumberSequence.new(size * s, 0)
				emitter.Speed = NumberRange.new(speed * s * 0.45, speed * s)
			end
		end)
		return emitter
	end
	local function ribbon(
		radius: number,
		height: number,
		speed: number,
		phase: number,
		tilt: number,
		width: number,
		span: number,
		color: Color3
	)
		local arc = Cosmos.arc(pivot, ColorSequence.new(color), span, 0.89)
		tintRing(
			arc,
			color,
			if id == "demon" then color:Lerp(def.secondary, 0.48) else color:Lerp(Fx.white, 0.21)
		)
		if id == "solar" then
			for _, beam in arc.beams do
				beam.Brightness = 1.05
				beam.LightEmission = 0.78
			end
		end
		table.insert(animations, function(t, s)
			local plane = CFrame.new(0, height * s, 0)
				* CFrame.Angles(0, t * 0.41 + phase, 0)
				* CFrame.Angles(tilt, 0, math.sin(t * 1.3 + phase) * tilt * 0.42)
			Cosmos.sweep(arc, radius * s, t * speed + phase, plane, width * s)
		end)
	end
	local function pillar(
		base: Color3,
		offset: number,
		width: number,
		height: number,
		period: number,
		pulsing: boolean?
	)
		local beam, tip =
			Cosmos.column(pivot, ColorSequence.new(base), width, Vector3.new(offset, 0, 0))
		local bottom = beam.Attachment0
		assert(bottom, "Aura pillar needs a ground attachment")
		table.insert(tints, function()
			beam.Color = palette(base, base:Lerp(Fx.white, 0.6), 0.24)
		end)
		table.insert(animations, function(t, s)
			local pulse = if pulsing
				then math.max(0, math.sin(t * math.pi * 2 / period)) ^ 13
				else 0.7 + 0.28 * math.sin(t * 6)
			beam.Enabled = pulse > 0.035
			bottom.Position = Vector3.new(offset * s, 0.12, 0)
			tip.Position = Vector3.new(offset * s, height * s * (0.68 + pulse * 0.32), 0)
			beam.Width0 = width * s * (0.22 + pulse * 0.78)
			beam.Width1 = beam.Width0 * 0.22
		end)
	end
	local function lightning(color: Color3, height: number, radius: number, count: number)
		for i = 1, count do
			local bolt = Geometry.bolt(pivot, ColorSequence.new(color), 6, 0.14)
			table.insert(tints, function()
				local colors = palette(color, Fx.white, 0.19)
				for _, beam in bolt.strokes do
					beam.Color = colors
				end
			end)
			local nextStrike = 0
			table.insert(animations, function(t, s)
				if t < nextStrike then
					return
				end
				nextStrike = t + 0.09 + i * 0.015
				local a = rng:NextNumber(0, math.pi * 2)
				local outward = Vector3.new(math.cos(a), 0, math.sin(a))
				Geometry.strike(
					bolt,
					(-outward * radius * 0.36 + Vector3.yAxis * height) * s,
					outward * radius * s + Vector3.yAxis * 0.35,
					0.68 * s,
					rng
				)
				local on = rng:NextNumber() > 0.25
				for _, beam in bolt.strokes do
					beam.Enabled = on
					beam.Width0 = 0.13 * s
					beam.Width1 = 0.085 * s
				end
			end)
		end
	end
	local primary = def.primary
	local pale = if id == "demon" then Color3.fromRGB(255, 81, 38) else primary:Lerp(Fx.white, 0.22)
	local blue = def.secondary
	local groundColor = if id == "arcanist" then blue else primary
	ring(if id == "wanderer" then 2.2 else 3.35, 0.08, 0.55, 0.08, 4, 1, groundColor, 0.78)
	particles(
		if id == "demon" or id == "arcanist" then Fx.fire else Fx.spark,
		pale,
		Vector3.new(0, 1.1, 0),
		if details then 8 else 3,
		3.6,
		if id == "demon" then 1.9 else 0.62,
		1.05
	)
	if details and id ~= "wanderer" then
		seal(
			3.54,
			0.13,
			if id == "solar" then 7 else -24,
			groundColor,
			id == "demon" or id == "celestial"
		)
		ring(2.72, 0.16, -0.82, 0.078, 8, 0.56, groundColor, 0.96)
		local light = Fx.light(pivot, primary, 21, 1.55)
		table.insert(tints, function()
			light.Color = primary:Lerp(tier.color, 0.075)
		end)
		table.insert(animations, function(t, s)
			local r, g, b = tier.accent.R, tier.accent.G, tier.accent.B
			local sheen = (r + g + b) / 3
			light.Brightness = 0.67 + sheen * 0.35 + s * (0.72 + 0.22 * math.sin(t * 3.2))
		end)
	end
	if id == "wanderer" then
		if details then
			for i = 1, 2 do
				ribbon(1.75, 2.1, 1.0, i * math.pi, 0.23, 0.25, 0.13, pale)
			end
		end
	elseif id == "demon" then
		table.insert(
			animations,
			AuraFlames.rise(
				pivot,
				primary,
				def.secondary,
				if spectacle then 8 else if details then 4 else 2
			)
		)
		for i = 1, if spectacle then 4 else 2 do
			ribbon(
				2.04 + i * 0.39,
				0.26 + i * 0.24,
				3.2 - i * 0.24,
				i * 1.7,
				0.12 + i * 0.12,
				0.32 + i * 0.06,
				0.32,
				primary
			)
		end
		if spectacle then
			local fire = particles(Fx.fire, primary, Vector3.new(0, 0.46, 0), 15, 4.6, 1.31, 0.97)
			fire.Brightness = 1.02
			fire.LightEmission = 0.63
			local nextWave = os.clock() + 0.8
			table.insert(animations, function(t, s)
				if t > nextWave then
					nextWave = t + 1.8
					Cosmos.wave(pivot, palette(primary, pale, 0.3), 1.4 * s, 5.4 * s, 0.7, 0.2 * s)
				end
			end)
		end
	elseif id == "arcanist" and spectacle then
		for i = 1, 3 do
			local height = 4.6 + i * 1.48
			local radius = 3.55 - i * 0.55
			local speed = (if i % 2 == 0 then -1 else 1) * (30 + 6 * i)
			seal(radius, height, speed, primary)
			ring(radius, height, speed / 30, 0.15, 4, 0.94, primary, 0.92)
		end
		pillar(pale, 0, 2.6, 12.2, 4.4, true)
		pillar(Fx.white, 0, 0.72, 13.5, 4.4, true)
		local charge = particles(Fx.soft, pale, Vector3.new(0, 5.3, 0), 3, 0.75, 1.8, 0.7)
		charge.LightEmission = 1
		local nextWave = os.clock() + 0.4
		table.insert(animations, function(t, s)
			local phase = (t / 4.4) % 1
			if phase > 0.19 and phase < 0.33 and t > nextWave then
				nextWave = t + 3.9
				Cosmos.wave(pivot, palette(primary, pale, 0.32), 1.0 * s, 6.3 * s, 0.62, 0.32 * s)
			end
		end)
	elseif id == "celestial" and spectacle then
		local crown = Cosmos.orb(pivot, "NebulaHeart", pivot.CFrame, 0.74, pale, 0.07)
		local moon = Cosmos.arc(pivot, ColorSequence.new(Fx.white), 0.57, 1)
		tintRing(moon, Fx.white, pale)
		for i = -2, 2 do
			local cloud = particles(
				Fx.smoke,
				primary,
				Vector3.new(i * 1.24, 8.15 + (i % 2) * 0.4, 0),
				6,
				1.4,
				3.65,
				1.7
			)
			cloud.LightEmission = 0.31
			cloud.Brightness = 0.92
			cloud.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.77),
				NumberSequenceKeypoint.new(0.42, 0.46),
				NumberSequenceKeypoint.new(1, 1),
			})
			cloud.SpreadAngle = Vector2.new(155, 155)
			if i % 2 == 0 then
				particles(Fx.spark, pale, Vector3.new(i * 1.32, 8.0, 0), 7, 6.8, 0.63, 1.65, true)
			end
		end
		table.insert(animations, function(t, s)
			local point = Vector3.new(
				1.5 * math.cos(t * 1.5),
				7.8 + 0.36 * math.sin(t * 2),
				1.5 * math.sin(t * 1.5)
			)
			crown.CFrame = pivot.CFrame * CFrame.new(point * s)
			crown.Size = Vector3.one * (0.78 * s)
			Cosmos.sweep(
				moon,
				1.58 * s,
				t * 1.7,
				CFrame.new(point * s) * CFrame.Angles(1.2, 0.4 + t * 0.5, 0.49),
				0.36 * s
			)
		end)
	elseif id == "prism" then
		ring(3.5, 0.11, 0.8, 0.14, 4, 1, Fx.white, 0.96)
		if spectacle then
			pillar(Color3.fromRGB(255, 43, 117), -0.64, 0.83, 10.2, 0)
			pillar(Color3.fromRGB(0, 220, 255), 0.64, 0.83, 10.2, 0)
			pillar(Fx.white, 0, 1.46, 13.2, 0)
			pillar(Fx.white, 0, 3.15, 12.5, 4.8, true)
			lightning(Fx.white, 10.4, 3.8, 2)
		end
	elseif id == "solar" then
		if details then
			local animate, tint = AuraSeal.compass(pivot, pale)
			table.insert(animations, animate)
			table.insert(tints, function()
				tint(tier.color, tier.accent)
			end)
			ring(4.2, 0.15, 0.27, 0.125, 4, 0.96, primary, 0.9)
			ring(4.38, 0.12, 0.27, 0.19, 16, 0.22, pale, 0.86)
		end
		for i = 1, if spectacle then 4 else 1 do
			ribbon(
				3.45 + i * 0.42,
				0.87 + 0.32 * i,
				if i % 2 == 0 then -1.7 else 1.65,
				i * 1.78,
				0.15 + 0.09 * i,
				0.52 + 0.12 * i,
				0.38,
				primary:Lerp(def.secondary, 0.33)
			)
		end
	elseif id == "abyssal" then
		ribbon(2.9, 0.25, -1.9, 1.2, 0, 0.27, 0.62, primary)
		if details then
			local shroud =
				Cosmos.orb(pivot, "AbyssShroud", pivot.CFrame, 3.6, Color3.fromRGB(17, 3, 35), 0.83)
			shroud.Material = Enum.Material.Glass
			table.insert(animations, function(_, s)
				shroud.CFrame = pivot.CFrame * CFrame.new(0, 2.4, 0)
				shroud.Size = Vector3.one * (3.2 + 0.56 * s)
			end)
		end
		if spectacle then
			local rim = Cosmos.orb(pivot, "EventHorizon", pivot.CFrame, 2.32, primary, 0.84)
			local hole =
				Cosmos.orb(pivot, "BlackHole", pivot.CFrame, 2.0, Color3.fromRGB(8, 2, 18), 0)
			hole.Material = Enum.Material.SmoothPlastic
			local disk = Cosmos.arc(pivot, ColorSequence.new(primary), 0.91, 1)
			local diskGlow = Cosmos.arc(pivot, ColorSequence.new(primary), 0.83, 0.53)
			tintRing(disk, primary, pale)
			tintRing(diskGlow, primary, pale)
			lightning(primary, 7.45, 3.5, 2)
			table.insert(tints, function()
				rim.Color = primary:Lerp(tier.color, 0.4)
			end)
			table.insert(animations, function(t, s)
				local frame = CFrame.new(0, (6.1 + 0.22 * math.sin(t * 3)) * s, 0)
				rim.CFrame, hole.CFrame = pivot.CFrame * frame, pivot.CFrame * frame
				rim.Size, hole.Size = Vector3.one * 2.3 * s, Vector3.one * 2.05 * s
				local plane = frame * CFrame.Angles(0.29, t * 0.84, 0.29)
				Cosmos.sweep(disk, 1.55 * s, -t * 2.8, plane, 0.59 * s)
				Cosmos.sweep(diskGlow, 1.84 * s, -t * 2.2, plane, 0.86 * s)
			end)
		end
	end

	local scale = Config.Space.AURA_MIN_SCALE
	local last = os.clock()
	local lastTier = -1
	Motion.watch(pivot, if details then 32 else 16, function(t)
		pivot.CFrame = CFrame.new(root.Position - Vector3.yAxis * footprint)
		local rawTier = if player then player:GetAttribute("EssenceTier") else nil
		local index = if typeof(rawTier) == "number" then rawTier else 1
		if index ~= lastTier then
			lastTier = index
			tier = Config.EssenceTiers[index] or Config.EssenceTiers[1]
			for _, setTint in tints do
				setTint(tier)
			end
		end
		local power = math.clamp(getPower(), 0, 1)
		local target = Config.Space.AURA_MIN_SCALE
			+ (Config.Space.AURA_MAX_SCALE - Config.Space.AURA_MIN_SCALE) * power
		if mode == "distant" then
			target = math.min(target, 1.2)
		end
		scale += (target - scale) * (1 - math.exp(-(t - last) * 7))
		last = t
		for _, animate in animations do
			animate(t, scale)
		end
	end)
	return function()
		pivot:Destroy()
	end
end

function ClassAura.apply(character: Model, classId: string, getPower: () -> number): () -> ()
	return build(character, classId, getPower, "full")
end

function ClassAura.applyLayers(
	character: Model,
	classId: string,
	getPower: () -> number,
	distant: boolean
): () -> ()
	return build(character, classId, getPower, if distant then "distant" else "layered")
end

return ClassAura
