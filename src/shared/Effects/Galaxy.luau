--!strict
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Streams = require(script.Parent.CosmicStreams)

local Galaxy = {}
local whiteGold = Color3.fromRGB(255, 246, 203)
local amber = Color3.fromRGB(255, 184, 53)
local tau = 2 * math.pi
local sectors = 7

type Look = {
	color: Color3,
	edge: Color3,
	radius: number,
	arms: number,
	curl: number,
	haze: number,
	lift: number,
}
local looks: { Look } = {
	{
		color = Color3.fromRGB(255, 143, 57),
		edge = Color3.fromRGB(193, 67, 120),
		radius = 16,
		arms = 2,
		curl = 2.4,
		haze = 5.6,
		lift = 2.8,
	},
	{
		color = Color3.fromRGB(255, 182, 70),
		edge = Color3.fromRGB(122, 89, 255),
		radius = 17,
		arms = 2,
		curl = 3.7,
		haze = 4.3,
		lift = 1.4,
	},
	{
		color = Color3.fromRGB(94, 211, 255),
		edge = Color3.fromRGB(118, 68, 255),
		radius = 19,
		arms = 3,
		curl = 4.3,
		haze = 2.8,
		lift = 0.58,
	},
	{
		color = Color3.fromRGB(255, 177, 50),
		edge = Color3.fromRGB(255, 64, 104),
		radius = 19,
		arms = 3,
		curl = 3.85,
		haze = 2.6,
		lift = 0.92,
	},
	{
		color = Color3.fromRGB(107, 255, 226),
		edge = Color3.fromRGB(188, 84, 255),
		radius = 20,
		arms = 4,
		curl = 4.65,
		haze = 2.9,
		lift = 1.25,
	},
}
local webColors = {
	Color3.fromRGB(68, 235, 255),
	Color3.fromRGB(197, 91, 255),
	Color3.fromRGB(255, 115, 149),
	Color3.fromRGB(255, 208, 87),
}

type Lane = {
	points: { Attachment },
	glow: { Beam },
	trace: { Beam },
	stars: { ParticleEmitter },
	dust: { ParticleEmitter },
	specks: { Part },
	web: { Beam },
}

local function curve(u: number, phase: number, look: Look, arm: number): Vector3
	local a = phase + look.curl * u
	local r = 1.55 + (look.radius - 1.55) * u ^ 1.15
	return Vector3.new(
		math.cos(a) * r,
		math.sin(u * 8.3 + arm * 1.8) * look.lift * u,
		math.sin(a) * r
	)
end

local function lane(pivot: BasePart): Lane
	local points: { Attachment } = table.create(sectors + 1)
	local glow: { Beam } = table.create(sectors)
	local trace: { Beam } = table.create(sectors)
	local stars: { ParticleEmitter } = {}
	local dust: { ParticleEmitter } = {}
	local specks: { Part } = {}
	local web: { Beam } = {}
	for i = 1, sectors + 1 do
		local point = Fx.attach(pivot, Vector3.zero)
		points[i] = point
		if i > 1 then
			local spread = Fx.beam(points[i - 1], point, ColorSequence.new(amber), 1.5, 1.4)
			spread.Transparency = NumberSequence.new(0.6)
			spread.Segments = 6
			spread.Brightness = 1
			glow[i - 1] = spread
			local filament = Fx.beam(points[i - 1], point, ColorSequence.new(amber), 0.38, 0.36)
			filament.Segments = 6
			trace[i - 1] = filament
		end
		if i % 2 == 0 then
			local salt = Fx.particles(
				point,
				Fx.spark,
				ColorSequence.new(whiteGold, amber),
				0,
				NumberRange.new(0.95, 1.72),
				NumberRange.new(0.7, 1.75),
				NumberSequence.new(0.72, 0.11)
			)
			salt.SpreadAngle = Vector2.new(170, 170)
			salt.LockedToPart = true
			table.insert(stars, salt)
			local clouds = Fx.particles(
				point,
				Fx.smoke,
				ColorSequence.new(amber),
				0,
				NumberRange.new(1.2, 2.1),
				NumberRange.new(0.35, 0.95),
				NumberSequence.new(3.2, 1.7)
			)
			clouds.SpreadAngle = Vector2.new(180, 180)
			clouds.LockedToPart = true
			clouds.LightEmission = 0.22
			clouds.Brightness = 1
			clouds.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.82),
				NumberSequenceKeypoint.new(0.42, 0.66),
				NumberSequenceKeypoint.new(1, 1),
			})
			table.insert(dust, clouds)
		end
	end
	for i = 1, 6 do
		specks[i] =
			Cosmos.orb(pivot, "OrbitingStar", pivot.CFrame, 0.21 + i % 3 * 0.13, whiteGold, 1)
	end
	return {
		points = points,
		glow = glow,
		trace = trace,
		stars = stars,
		dust = dust,
		specks = specks,
		web = web,
	}
end

function Galaxy.create(anchor: BasePart)
	local pivot = Fx.pivot("GalaxyCore", anchor.CFrame, anchor)
	local disk = Fx.pivot("TiltedGalaxyDisc", pivot.CFrame, pivot)
	local core = Cosmos.orb(pivot, "Nucleus", pivot.CFrame, 4.5, whiteGold, 0)
	local halo = Cosmos.orb(pivot, "GoldCorona", pivot.CFrame, 7.5, amber, 0.79)
	local light = Fx.light(core, whiteGold, 46, 4.6)
	local ring = Geometry.circle(disk, ColorSequence.new(whiteGold, amber), 4, 1, 0.3, 0.83)
	local outer = Geometry.circle(disk, ColorSequence.new(amber), 8, 0.49, 0.38, 0.72)
	local arms: { Lane } = table.create(4)
	for i = 1, 4 do
		arms[i] = lane(disk)
	end
	for arm, item in arms do
		for i = 4, sectors, 2 do
			local to = arms[arm % #arms + 1].points[i + 1]
			local bridge =
				Fx.beam(item.points[i], to, ColorSequence.new(webColors[arm]), 0.42, 0.24)
			bridge.CurveSize0, bridge.CurveSize1 = 2.7, -2.4
			bridge.Transparency = NumberSequence.new(0.26, 0.69)
			table.insert(item.web, bridge)
		end
	end
	local beamColor = ColorSequence.new(whiteGold, amber)
	local shaft, up = Cosmos.column(pivot, beamColor, 3.1, Vector3.zero)
	local jet, down = Cosmos.column(pivot, beamColor, 4.4, Vector3.zero)
	local shaftGlow, upGlow = Cosmos.column(pivot, ColorSequence.new(amber), 9, Vector3.zero)
	local fountain = Fx.particles(
		core,
		Fx.spark,
		beamColor,
		0,
		NumberRange.new(0.54, 1.3),
		NumberRange.new(2.8, 9.5),
		NumberSequence.new(1.05, 0.1)
	)
	fountain.SpreadAngle = Vector2.new(38, 38)

	local stage, level, progress = 1, -1, 0
	local pulseAt, nextLod, nextFrame = 0, 0, 0
	local detail = 0
	local dirty = true
	local tilt = anchor.CFrame.Rotation * CFrame.Angles(0.53, 0, -0.24)

	local function updateLayers()
		local look = looks[stage]
		local enabled = detail > 0
		core.Transparency = if enabled then 0 else 1
		halo.Transparency = if enabled then 0.76 else 1
		light.Enabled = detail == 2
		fountain.Enabled = detail == 2
		fountain.Rate = if stage == 4 then 19 else 9
		shaft.Enabled, shaftGlow.Enabled = enabled, enabled
		jet.Enabled = enabled and stage == 4
		for _, b in outer.beams do
			b.Enabled = enabled and stage >= 2
			b.Color = ColorSequence.new(look.color, look.edge)
		end
		for _, b in ring.beams do
			b.Enabled = enabled and stage > 1
		end
		for arm, item in arms do
			local visible = enabled and arm <= look.arms
			local color = if stage == 5 then webColors[arm] else look.color
			local hues = ColorSequence.new(color, look.edge)
			local center = ColorSequence.new(color:Lerp(whiteGold, 0.21), color)
			local phase = (arm - 1) * tau / look.arms
			for i, point in item.points do
				local u = (i - 1) / sectors
				local at = curve(u, phase, look, arm)
				local tangent = curve(math.min(1.01, u + 0.01), phase, look, arm) - at
				point.CFrame = CFrame.fromMatrix(at, tangent.Unit, Vector3.yAxis)
			end
			for i, b in item.trace do
				local taper = 1.12 - 0.77 * (i - 1) / #item.trace
				local endTaper = 1.12 - 0.77 * i / #item.trace
				local band = if stage == 1 then 3.9 else 2.25
				local length = (item.points[i + 1].Position - item.points[i].Position).Magnitude
				b.CurveSize0, b.CurveSize1 = length * 0.33, length * 0.33
				b.Color = center
				b.Width0, b.Width1 = taper * 0.8, endTaper * 0.8
				b.Transparency = NumberSequence.new(
					if stage == 1 then (if i % 2 == 0 then 0.79 else 0.47) else 0.08
				)
				b.Enabled = visible
				local fog = item.glow[i]
				fog.CurveSize0, fog.CurveSize1 = b.CurveSize0, b.CurveSize1
				fog.Color = hues
				fog.Width0, fog.Width1 = 0.42 + taper * band, 0.42 + endTaper * band
				fog.Transparency = NumberSequence.new(if stage == 1 then 0.62 else 0.68)
				fog.Enabled = visible
			end
			for _, star in item.stars do
				star.Color, star.Rate = center, if stage == 1 then 13 else 19
				star.Enabled = visible and detail == 2
			end
			for _, clouds in item.dust do
				clouds.Color = hues
				clouds.Rate = if stage <= 2 then 6 else 3
				clouds.Size = NumberSequence.new(look.haze, look.haze * 0.55)
				clouds.Enabled = visible and detail == 2
			end
			for _, speck in item.specks do
				speck.Color = color:Lerp(whiteGold, 0.59)
				speck.Transparency = if visible and detail == 2 then 0 else 1
			end
			for _, link in item.web do
				link.Enabled = enabled and stage == 5
			end
		end
	end

	Motion.watch(pivot, 30, function(t)
		if t >= nextLod then
			nextLod = t + 0.35
			local character = Players.LocalPlayer.Character
			local root = character and character.PrimaryPart
			local sameFloor = root ~= nil
				and Motion.floor(root.Position.Y) == Motion.floor(anchor.Position.Y)
			local lod = if sameFloor
					and Cosmos.near(anchor.Position, 155)
					and not Motion.isReduced()
				then 2
				elseif sameFloor and Cosmos.near(anchor.Position, 210) then 1
				else 0
			dirty = dirty or lod ~= detail
			detail = lod
		end
		if dirty then
			dirty = false
			updateLayers()
		end
		if detail == 0 or t < nextFrame then
			return
		end
		nextFrame = t + (if detail == 2 then 0 else 0.08)
		local growth =
			math.clamp((level + progress) / Config.Space.GALAXY_STAGES[stage].maxLevel, 0, 1)
		local flash = math.max(0, 1 - (t - pulseAt) / 1.25)
		local diameter = 3.4 + stage * 0.62 + growth + flash * 2.7
		disk.CFrame = CFrame.new(anchor.Position) * tilt * CFrame.Angles(0, t * 0.33 % tau, 0)
		core.Size = Vector3.one * diameter
		halo.Size = Vector3.one * (diameter * 1.52 + 0.33 * math.sin(t * 3))
		light.Brightness = 4.3 + 2.2 * growth + flash * 4
		local axis = if stage == 4 then tilt.UpVector else Vector3.yAxis
		local height = if stage == 4 then 57 else if stage == 1 then 34 else 44
		up.Position, upGlow.Position =
			pivot.CFrame:VectorToObjectSpace(axis) * height,
			pivot.CFrame:VectorToObjectSpace(axis) * height * 0.89
		down.Position = -up.Position * 0.77
		shaft.Width0 = (if stage == 4 then 5.6 else 2.65) + 0.52 * math.sin(t * 3.4) + flash
		shaft.Width1 = shaft.Width0 * 0.12
		shaftGlow.Width0, shaftGlow.Width1 = shaft.Width0 * 2.8, 0.6
		Geometry.resize(ring, if stage == 2 then 9.4 else diameter + 0.85, 0, CFrame.identity)
		Geometry.resize(
			outer,
			if stage == 2 then 13.5 else looks[stage].radius * 0.79,
			-t * 0.46,
			CFrame.new(0, -0.4, 0)
		)
		if detail == 2 then
			for arm = 1, looks[stage].arms do
				local look = looks[stage]
				for i, speck in arms[arm].specks do
					local u = (t * (0.076 + i * 0.007) + i * 0.182) % 1
					local a = (arm - 1) * tau / look.arms + math.sin(t * 1.9 + i) * 0.18
					local star = curve(u, a, look, arm) + Vector3.yAxis * math.sin(t * 2 + i) * 1.15
					speck.CFrame = disk.CFrame * CFrame.new(star)
					speck.Transparency = 1 - math.sin(u * math.pi) ^ 0.35
				end
			end
		end
	end)

	return {
		setState = function(nextStage: number, nextLevel: number, nextProgress: number)
			local clamped = math.clamp(math.floor(nextStage), 1, #looks)
			local levelUp = clamped == stage and level >= 0 and nextLevel > level
			dirty = dirty or stage ~= clamped
			stage, level, progress = clamped, nextLevel, math.clamp(nextProgress, 0, 1)
			if levelUp and Cosmos.near(anchor.Position, 250) then
				pulseAt = os.clock()
				local look = looks[stage]
				local palette = ColorSequence.new(whiteGold, look.color)
				Cosmos.sparks(pivot, palette, 42, 19, 1.25)
				Cosmos.wave(pivot, palette, 3.5, look.radius * 1.38, 1.05, 0.85)
			end
		end,
		feed = function(from: Vector3, amount: number)
			Streams.feed(from, anchor.Position, whiteGold, amount, false)
		end,
		evolve = function(nextStage: number)
			stage = math.clamp(math.floor(nextStage), 1, #looks)
			dirty = true
			if not Cosmos.near(anchor.Position, 300) then
				return
			end
			local look = looks[stage]
			local color = ColorSequence.new(whiteGold, look.color)
			local event = Fx.pivot("GalaxyEvolution", anchor.CFrame, Workspace)
			Debris:AddItem(event, 3.1)
			Cosmos.wave(event, color, look.radius, 0.5, 0.59, 0.96, tilt)
			task.delay(0.58, function()
				if not event.Parent or not pivot.Parent then
					return
				end
				pulseAt = os.clock()
				Cosmos.sparks(event, color, 100, 35, 1.85)
				Cosmos.wave(event, color, 1.8, look.radius * 2.15, 1.45, 1.55, tilt)
				if not Motion.isReduced() then
					Cosmos.wave(
						event,
						ColorSequence.new(look.edge, whiteGold),
						2,
						look.radius * 1.76,
						1.25,
						1.07,
						CFrame.Angles(0.97, 0.4, 0.19)
					)
					local flash, tip = Cosmos.column(event, color, 13, Vector3.zero)
					tip.Position = Vector3.yAxis * 80
					Fx.tween(
						flash,
						TweenInfo.new(1.2, Enum.EasingStyle.Quad),
						{ Width0 = 0, Width1 = 0 }
					)
				end
			end)
		end,
		destroy = function()
			pivot:Destroy()
		end,
	}
end

return Galaxy
