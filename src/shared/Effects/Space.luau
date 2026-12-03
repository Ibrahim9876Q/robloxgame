--!strict
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Types = require(script.Parent.Parent.Types)
local Constellation = require(script.Parent.Constellation)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Galaxy = require(script.Parent.Galaxy)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Streams = require(script.Parent.CosmicStreams)

local Space = {}
local gold = Color3.fromRGB(255, 195, 68)
local pink = Color3.fromRGB(239, 84, 246)
local violet = Color3.fromRGB(127, 67, 255)
local cyan = Color3.fromRGB(88, 221, 255)
local ice = Color3.fromRGB(187, 246, 255)
local rng = Random.new()
local moonCracks = setmetatable({} :: { [Model]: { Geometry.Bolt } }, { __mode = "k" })
local pulseInfo = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local function modelOf(name: string): (Model, Part)
	local model = Instance.new("Model")
	model.Name = name
	local root = Fx.pivot("Pivot", CFrame.identity, model)
	model.PrimaryPart = root
	return model, root
end

local function starShape(parent: Instance, frame: CFrame, size: number, color: Color3)
	local outer = Cosmos.orb(parent, "FlareHalo", frame, size * 1.75, color, 0.73)
	local nucleus =
		Cosmos.orb(parent, "WhiteCore", frame, size * 0.7, color:Lerp(Fx.white, 0.8), 0.06)
	for i = 1, 4 do
		local scale = if i <= 2 then 1 else 0.46
		local spoke = Fx.part(
			"FlareSpoke",
			Vector3.new(size * scale * 1.52, size * 0.23, size * 0.23),
			frame * CFrame.Angles(0, 0, (i - 1) * math.pi * 0.25),
			color,
			0.08
		)
		spoke.Parent = nucleus
		Fx.weld(spoke, nucleus)
	end
	return nucleus, outer
end

function Space.star(): Model
	local model, root = modelOf("FallingStar")
	local reduced = Motion.isReduced()
	local palette = ColorSequence.new(Fx.white, gold)
	local traveler = Fx.pivot("FallingFlare", CFrame.identity, root)
	local nucleus, halo = starShape(traveler, CFrame.identity, 1.12, gold)
	local trail = Cosmos.trail(nucleus, palette, 0.96, if reduced then 0.19 else 0.48)
	local sawFall = false
	local trailCut = false
	Motion.watch(root, if reduced then 16 else 30, function(t)
		if not model.Parent then
			return
		end
		local position = root.Position
		-- ResourceController owns the pickup's fall and model pivot. Follow that motion with a trail.
		local frame = CFrame.new(position + Vector3.yAxis * 0.72)
			* CFrame.Angles(t * 0.9, t * 1.6, 0.25)
		nucleus.CFrame, halo.CFrame = frame, frame
		local landsAt = model:GetAttribute("LandsAt")
		if typeof(landsAt) == "number" and Workspace:GetServerTimeNow() < landsAt then
			sawFall = true
			return
		end
		if not trailCut then
			trailCut = true
			trail:Destroy()
			-- The motion watcher can run before the resource controller's final ground pivot.
			if sawFall then
				return
			end
		end
		Motion.unwatch(root)
		if sawFall and Cosmos.near(position, 135) then
			local land =
				Fx.pivot("StarLanding", CFrame.new(position + Vector3.yAxis * 0.18), Workspace)
			Debris:AddItem(land, 1.05)
			Cosmos.sparks(land, palette, 13, 9, 0.61)
			if not Motion.isReduced() then
				Cosmos.wave(land, palette, 0.36, 2.9, 0.43, 0.15)
			end
		end
	end)
	return model
end

function Space.nebulaWisp(): Model
	local model, root = modelOf("NebulaWisp")
	local reduced = Motion.isReduced()
	local palette = ColorSequence.new(pink, violet)
	local nucleus =
		Cosmos.orb(root, "CondensedGas", CFrame.identity, 1.07, pink:Lerp(Fx.white, 0.43), 0.18)
	local fog = Fx.particles(
		root,
		Fx.smoke,
		palette,
		if reduced then 7 else 17,
		NumberRange.new(1.02, 1.7),
		NumberRange.new(0.5, 2.9),
		NumberSequence.new(3.7, 1.2)
	)
	fog.SpreadAngle = Vector2.new(180, 180)
	fog.LightEmission = 0.58
	local sparks = Fx.particles(
		root,
		Fx.spark,
		ColorSequence.new(Fx.white, pink),
		if reduced then 2 else 6,
		NumberRange.new(0.55, 1.1),
		NumberRange.new(0.7, 2.1),
		NumberSequence.new(0.51, 0)
	)
	sparks.SpreadAngle = Vector2.new(180, 180)
	local arc = Cosmos.arc(root, ColorSequence.new(violet, pink), 0.7, 0.59)
	local step = rng:NextNumber(0, 6)
	if reduced then
		for _, beam in arc.beams do
			beam.Enabled = false
		end
	end
	Motion.watch(root, if reduced then 12 else 21, function(now)
		if not model.Parent then
			return
		end
		local t = now + step
		local scale = model:GetScale()
		nucleus.Size = Vector3.one * ((1.05 + 0.21 * math.sin(t * 3.5)) * scale)
		if sparks.Enabled and not reduced then
			Cosmos.sweep(
				arc,
				(1.41 + 0.2 * math.sin(t * 2)) * scale,
				t * 1.9,
				CFrame.Angles(0.57, t * 0.9, 0.2),
				0.67 * scale
			)
		end
	end)
	return model
end

local function collect(model: Model, target: BasePart?, color: Color3)
	local position = model:GetPivot().Position
	local parent = model.Parent
	model:Destroy()
	if not parent or not Cosmos.near(position, 145) then
		return
	end
	local palette = ColorSequence.new(Fx.white, color)
	local pivot = Fx.pivot("ResourceCollection", CFrame.new(position), Workspace)
	Debris:AddItem(pivot, 0.95)
	Cosmos.sparks(pivot, palette, 14, 11, 0.83)
	if not target or not target.Parent then
		return
	end
	local bead =
		Cosmos.orb(pivot, "GatheredLight", pivot.CFrame, 0.69, color:Lerp(Fx.white, 0.45), 0.05)
	local trail = Cosmos.trail(bead, palette, 0.65, 0.23)
	local start = os.clock()
	Motion.watch(bead, 40, function(t)
		if t - start >= 0.31 or not target.Parent then
			bead.Transparency = 1
			trail.Enabled = false
			return
		end
		local progress = math.clamp((t - start) / 0.31, 0, 1)
		bead.CFrame = CFrame.new(
			position:Lerp(target.Position, progress ^ 0.82)
				+ Vector3.yAxis * math.sin(progress * math.pi) * 2.7
		)
	end)
end

function Space.collect(model: Model, target: BasePart?, kind: Types.ResourceKind)
	collect(model, target, if kind == "star" then gold else pink)
end

function Space.moonNode(): Model
	local model, root = modelOf("MoonNode")
	local count = if Motion.isReduced() then 3 else 6
	for i = 1, count do
		local a = i * 2.4
		local r = if i == 1 then 0 else 1.6
		local index = 1 + (i % 3)
		local rock = Fx.part(
			"LunarBasalt",
			Vector3.new(2 + index * 0.59, 1.5 + index * 0.35, 2.45 + index * 0.28),
			CFrame.new(math.cos(a) * r, 0.76 + index * 0.39, math.sin(a) * r)
				* CFrame.Angles(a * 0.27, a, 0.3 + a * 0.08),
			Color3.fromRGB(54 + index * 15, 61 + index * 11, 96 + index * 12),
			0
		)
		rock.Material = Enum.Material.Slate
		rock.Parent = root
	end
	local cracks: { Geometry.Bolt } = {}
	local palette = ColorSequence.new(cyan, Color3.fromRGB(132, 119, 255))
	for i = 1, count do
		local a = i * math.pi * 2 / count
		local bolt = Geometry.bolt(root, palette, 3, 0.13)
		Geometry.strike(
			bolt,
			Vector3.new(math.cos(a) * 1.3, 3.06, math.sin(a) * 1.3),
			Vector3.new(math.cos(a + 0.6) * 2.55, 0.91, math.sin(a + 0.6) * 2.55),
			0.39,
			rng
		)
		for _, beam in bolt.strokes do
			beam.Enabled = i <= 2
		end
		cracks[i] = bolt
	end
	moonCracks[model] = cracks
	return model
end

function Space.mineHit(node: Model, hpFraction: number)
	local primary = node.PrimaryPart
	if not primary then
		return
	end
	local hp = math.clamp(hpFraction, 0, 1)
	local cracks = moonCracks[node]
	if cracks then
		for i, bolt in cracks do
			for _, beam in bolt.strokes do
				beam.Enabled = i <= math.ceil(2 + (1 - hp) * (#cracks - 2))
				beam.Width0 = 0.11 + (1 - hp) * 0.13
			end
		end
	end
	if Cosmos.near(primary.Position, 95) then
		local impact = Fx.pivot("MiningSparks", primary.CFrame * CFrame.new(0, 2.1, 0), Workspace)
		Cosmos.sparks(impact, ColorSequence.new(ice, cyan), 11, 12 + (1 - hp) * 6, 0.68)
		local flash = Fx.light(impact, cyan, 10, 2.6)
		Fx.tween(flash, TweenInfo.new(0.22), { Brightness = 0 })
		Debris:AddItem(impact, 0.95)
	end
end

function Space.mineBreak(node: Model)
	local position = node:GetPivot().Position
	if not Cosmos.near(position, 120) then
		return
	end
	local pivot = Fx.pivot("LunarFracture", CFrame.new(position + Vector3.yAxis * 1.45), Workspace)
	Debris:AddItem(pivot, 1.05)
	local colors = ColorSequence.new(Fx.white, cyan)
	Cosmos.sparks(pivot, colors, 37, 19, 1.05)
	Cosmos.wave(pivot, colors, 0.68, 7.8, 0.57, 0.33, CFrame.new(0, -1.3, 0))
	local reduced = Motion.isReduced()
	for i = 1, if reduced then 3 else 9 do
		local a = i * 2.399
		local shard = Fx.part(
			"BasaltFragment",
			Vector3.one * rng:NextNumber(0.29, 0.72),
			pivot.CFrame,
			if i % 3 == 0 then cyan else Color3.fromRGB(101, 115, 166),
			0.1
		)
		shard.Parent = pivot
		local out = Vector3.new(math.cos(a) * 5.8, rng:NextNumber(1.1, 5.6), math.sin(a) * 5.8)
		Fx.tween(shard, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pivot.Position + out) * CFrame.Angles(a, i, -a),
			Transparency = 1,
			Size = Vector3.one * 0.13,
		})
	end
end

function Space.cometIncoming(target: Vector3, landsAt: number): Model
	local model, root = modelOf("CometIncoming")
	local path = Vector3.new(-176, 180, 104)
	local remaining = math.max(0.04, landsAt - Workspace:GetServerTimeNow())
	root.CFrame = CFrame.lookAt(target + path, target)
	local core = Cosmos.orb(root, "IceComet", root.CFrame, 4.2, ice, 0.02)
	local colors = ColorSequence.new(ice, cyan)
	local reduced = Motion.isReduced()
	local inner = Cosmos.trail(core, colors, 8.5, if reduced then 0.36 else 1.05)
	if not reduced then
		local skin = Cosmos.orb(root, "IonMantle", root.CFrame, 6.1, cyan, 0.67)
		Fx.weld(skin, core)
		Cosmos.trail(core, ColorSequence.new(cyan, violet), 12.8, 1.23)
		local light = Fx.light(core, cyan, 32, 3.6)
		Fx.tween(light, pulseInfo, { Brightness = 5.5 })
	end
	Motion.watch(root, 44, function()
		local left = math.clamp((landsAt - Workspace:GetServerTimeNow()) / remaining, 0, 1)
		local position = target + path * left ^ 1.6
		core.CFrame = CFrame.lookAt(position, position - path)
		inner.Enabled = model.Parent ~= nil and Cosmos.near(position, 480)
	end)
	Debris:AddItem(model, remaining)
	return model
end

function Space.cometImpact(position: Vector3): Model
	local model, root = modelOf("CometImpact")
	root.CFrame = CFrame.new(position)
	local palette = ColorSequence.new(ice, cyan)
	local reduced = Motion.isReduced()
	local rim = Geometry.circle(root, ColorSequence.new(violet, cyan), 4, 1, 0.59, 0.82)
	Geometry.resize(rim, 5.95, 0, CFrame.new(0, 0.16, 0))
	for i = 1, if reduced then 5 else 10 do
		local a = i * math.pi * 2 / (if reduced then 5 else 10)
		local r = 4.7 + (i % 3) * 0.48
		local scorched = Fx.part(
			"ImpactRim",
			Vector3.new(2.48, 0.38 + (i % 3) * 0.27, 1.13),
			root.CFrame
				* CFrame.new(math.cos(a) * r, 0.1, math.sin(a) * r)
				* CFrame.Angles(0, -a + 0.3, 0.06),
			Color3.fromRGB(24, 28, 55),
			0
		)
		scorched.Material = Enum.Material.Basalt
		scorched.Parent = root
	end
	local crystal = Fx.part(
		"CometShard",
		Vector3.new(2.2, 4.1, 2.2),
		root.CFrame * CFrame.new(0, 1.9, 0) * CFrame.Angles(0.6, 0.4, 0.42),
		ice,
		0.09
	)
	crystal.Parent = root
	local glow = Cosmos.orb(root, "CraterGlow", root.CFrame * CFrame.new(0, 1, 0), 4.8, cyan, 0.75)
	Fx.tween(glow, pulseInfo, { Size = Vector3.one * 5.8, Transparency = 0.9 })
	if Cosmos.near(position, 220) then
		Cosmos.wave(root, palette, 1.5, if reduced then 16 else 26, 0.8, 0.85)
		Cosmos.sparks(root, palette, 64, 31, 1.18)
	end
	if not reduced then
		Fx.light(crystal, cyan, 27, 3.6)
		local steam = Fx.particles(
			crystal,
			Fx.smoke,
			ColorSequence.new(cyan, violet),
			12,
			NumberRange.new(1.0, 1.9),
			NumberRange.new(3.1, 5.6),
			NumberSequence.new(3.8, 1.2)
		)
		steam.SpreadAngle = Vector2.new(70, 70)
		Motion.watch(root, 4, function()
			steam.Enabled = Cosmos.near(root.Position, 160) and not Motion.isReduced()
		end)
	end
	return model
end

function Space.cometClaim(model: Model)
	collect(model, nil, cyan)
end

function Space.constellationPad(pad: BasePart, state: "idle" | "next" | "done")
	Constellation.pad(pad, state)
end

function Space.constellationComplete(center: Vector3, color: Color3)
	Constellation.complete(center, color)
end

export type GalaxyHandle = {
	setState: (stage: number, level: number, progress: number) -> (),
	feed: (from: Vector3, amount: number) -> (),
	evolve: (stage: number) -> (),
	destroy: () -> (),
}

function Space.galaxy(anchor: BasePart): GalaxyHandle
	return Galaxy.create(anchor)
end

function Space.voidFeed(from: Vector3, center: Vector3, color: Color3)
	Streams.feed(from, center, color, 100, true)
end

function Space.solarCharge(character: Model, active: boolean)
	local old = character:FindFirstChild("SolarCharge")
	if old then
		if not active then
			old:Destroy()
		end
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not active or not root or not root:IsA("BasePart") then
		return
	end
	local reduced = Motion.isReduced()
	local effect = Fx.pivot("SolarCharge", root.CFrame, character)
	Fx.weld(effect, root)
	local sun = ColorSequence.new(Color3.fromRGB(255, 244, 168), Color3.fromRGB(255, 132, 35))
	local halo = Geometry.circle(effect, sun, 4, 1, 0.23, 0.82)
	local dust = Fx.particles(
		effect,
		Fx.spark,
		sun,
		if reduced then 6 else 19,
		NumberRange.new(0.6, 1.27),
		NumberRange.new(3.3, 8),
		NumberSequence.new(0.72, 0)
	)
	dust.SpreadAngle = Vector2.new(47, 47)
	dust.Acceleration = Vector3.yAxis * 5
	if not reduced then
		local light = Fx.light(effect, gold, 14, 2.4)
		Fx.tween(light, pulseInfo, { Brightness = 4.2 })
	end
	Motion.watch(effect, 20, function(t)
		Geometry.resize(halo, 2.1 + math.sin(t * 5.3) * 0.36, 0, CFrame.new(0, -1.6, 0))
		dust.Rate = if Motion.isReduced() then 6 else if reduced then 6 else 19
	end)
end

return Space
