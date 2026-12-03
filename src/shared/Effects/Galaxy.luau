--!strict
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Streams = require(script.Parent.CosmicStreams)

local Galaxy = {}

type StageLook = {
	color: Color3,
	edge: Color3,
	radius: number,
	arms: number,
	curl: number,
	thickness: number,
	tilt: number,
}
local looks: { StageLook } = {
	{
		color = Color3.fromRGB(255, 157, 85),
		edge = Color3.fromRGB(224, 83, 170),
		radius = 13,
		arms = 2,
		curl = 2.1,
		thickness = 4.8,
		tilt = 0.13,
	},
	{
		color = Color3.fromRGB(248, 111, 255),
		edge = Color3.fromRGB(104, 74, 255),
		radius = 17,
		arms = 3,
		curl = 2.95,
		thickness = 7.2,
		tilt = 0.19,
	},
	{
		color = Color3.fromRGB(116, 210, 255),
		edge = Color3.fromRGB(124, 77, 255),
		radius = 22,
		arms = 3,
		curl = 4.85,
		thickness = 2.8,
		tilt = 0.28,
	},
	{
		color = Color3.fromRGB(255, 177, 73),
		edge = Color3.fromRGB(255, 50, 112),
		radius = 24,
		arms = 4,
		curl = 4.2,
		thickness = 2.2,
		tilt = 0.35,
	},
	{
		color = Color3.fromRGB(134, 255, 232),
		edge = Color3.fromRGB(194, 88, 255),
		radius = 27,
		arms = 4,
		curl = 5.6,
		thickness = 4.6,
		tilt = 0.42,
	},
}

type Knot = { point: Attachment, star: ParticleEmitter, mist: ParticleEmitter? }

function Galaxy.create(anchor: BasePart)
	local pivot = Fx.pivot("GalaxyCore", anchor.CFrame, anchor)
	local reduced = Motion.isReduced()
	local core = Cosmos.orb(pivot, "Nucleus", pivot.CFrame, 3, Fx.white, 0.03)
	local halo = Cosmos.orb(pivot, "NucleusHalo", pivot.CFrame, 5, Fx.white, 0.77)
	local light = Fx.light(core, looks[1].color, 36, 2.7)
	local ring = Geometry.circle(pivot, ColorSequence.new(looks[1].color), 4, 1, 0.29, 0.69)
	local plasma = Fx.particles(
		pivot,
		Fx.soft,
		ColorSequence.new(looks[1].color),
		4,
		NumberRange.new(0.52, 1.05),
		NumberRange.new(0.15, 1.25),
		NumberSequence.new(5.2, 2)
	)
	plasma.SpreadAngle = Vector2.new(180, 180)
	local jets: { Beam } = {}
	for _, sign in { -1, 1 } do
		local jet, tip = Cosmos.column(
			pivot,
			ColorSequence.new(looks[4].edge, looks[4].color),
			2.5,
			Vector3.zero
		)
		tip.Position = Vector3.yAxis * 33 * sign
		jet.Enabled = false
		table.insert(jets, jet)
	end
	local arms: { { Knot } } = {}
	local links: { Beam } = {}
	local count = 7
	for arm = 1, 4 do
		local knots: { Knot } = table.create(count)
		arms[arm] = knots
		for i = 1, count do
			local point = Fx.attach(pivot, Vector3.zero)
			local star = Fx.particles(
				point,
				Fx.spark,
				ColorSequence.new(Fx.white),
				0,
				NumberRange.new(1.45, 2.45),
				NumberRange.new(0.35, 1.6),
				NumberSequence.new(0.71, 0.16)
			)
			star.SpreadAngle = Vector2.new(160, 160)
			star.LockedToPart = true
			local mist: ParticleEmitter?
			if i % 2 == 1 then
				local cloud = Fx.particles(
					point,
					Fx.smoke,
					ColorSequence.new(looks[1].edge),
					0,
					NumberRange.new(1.35, 2.5),
					NumberRange.new(1, 2.6),
					NumberSequence.new(5, 1.7)
				)
				cloud.SpreadAngle = Vector2.new(180, 180)
				cloud.LightEmission = 0.75
				cloud.LockedToPart = true
				mist = cloud
			end
			knots[i] = { point = point, star = star, mist = mist }
			if i > 2 then
				local link =
					Fx.beam(knots[i - 2].point, point, ColorSequence.new(Fx.white), 0.18, 0.06)
				link.Segments = 1
				link.Transparency = NumberSequence.new(0.42, 0.83)
				link.Enabled = false
				table.insert(links, link)
			end
		end
	end
	local stage, level, progress = 1, -1, 0
	local pulseAt = 0
	local active = false
	local dirty = true
	local nextLod = 0

	local function updateLayers()
		local look = looks[stage]
		local colors = ColorSequence.new(look.color, look.edge)
		core.Color = look.color:Lerp(Fx.white, 0.68)
		halo.Color = look.edge
		light.Color = look.color
		light.Enabled = active and not reduced
		plasma.Color = colors
		plasma.Enabled = active
		for _, jet in jets do
			jet.Color = colors
			jet.Enabled = active and not reduced and stage >= 4
		end
		for _, beam in ring.beams do
			beam.Color = colors
			beam.Enabled = active
		end
		for _, link in links do
			link.Color = colors
			link.Enabled = active and not reduced and stage == 5
		end
		for arm, knots in arms do
			local enabled = active and arm <= math.min(look.arms, if reduced then 2 else 4)
			for i, knot in knots do
				knot.star.Color = ColorSequence.new(look.color:Lerp(Fx.white, 0.54), look.edge)
				knot.star.Rate = if reduced then 3 else 6
				knot.star.Enabled = enabled and (not reduced or i % 2 == 1)
				if knot.mist then
					knot.mist.Color = colors
					knot.mist.Size = NumberSequence.new(look.thickness, look.thickness * 0.62)
					knot.mist.Rate = if stage < 3 then 5 else 3
					knot.mist.Enabled = enabled and not reduced
				end
			end
		end
	end

	Motion.watch(pivot, 24, function(t)
		if t >= nextLod then
			nextLod = t + 0.3
			local nearby = Cosmos.near(anchor.Position, if active then 215 else 185)
			local setting = Motion.isReduced()
			dirty = dirty or nearby ~= active or reduced ~= setting
			active, reduced = nearby, setting
		end
		if dirty then
			dirty = false
			updateLayers()
		end
		local look = looks[stage]
		local flash = math.max(0, 1 - (t - pulseAt) / 1.25)
		local growth =
			math.clamp((level + progress) / Config.Space.GALAXY_STAGES[stage].maxLevel, 0, 1)
		local diameter = 3.7 + stage * 0.53 + growth * 1.25 + flash * 2.5
		if not active then
			return
		end
		pivot.CFrame = anchor.CFrame
		core.CFrame = anchor.CFrame
		halo.CFrame = anchor.CFrame
		core.Size = Vector3.one * diameter
		halo.Size = Vector3.one * (diameter * 1.5 + 0.38 * math.sin(t * 3))
		local disk = CFrame.Angles(look.tilt, t * 0.16, 0.16)
		local radius = look.radius * (0.89 + 0.16 * growth)
		light.Brightness = 2.2 + flash * 3.8 + growth
		ring.width = (0.23 + growth * 0.15 + flash * 0.35)
		Geometry.resize(ring, diameter + 1.8, t * 0.43, disk)
		for arm, knots in arms do
			if arm > math.min(look.arms, if reduced then 2 else 4) then
				break
			end
			for i, knot in knots do
				if reduced and i % 2 == 0 then
					continue
				end
				local u = i / count
				local a = t * (0.75 - u * 0.29)
					+ (arm - 1) * math.pi * 2 / math.min(#arms, look.arms)
					+ u * look.curl
				local r = 2 + u * radius
				knot.point.Position = disk:PointToWorldSpace(
					Vector3.new(
						math.cos(a) * r,
						math.sin(a * 1.4 + u * 5) * look.thickness * (1 - 0.65 * u),
						math.sin(a) * r
					)
				)
			end
		end
	end)

	return {
		setState = function(nextStage: number, nextLevel: number, nextProgress: number)
			local previous = level
			local clamped = math.clamp(math.floor(nextStage), 1, #looks)
			dirty = dirty or stage ~= clamped
			local levelUp = stage == clamped and previous >= 0 and nextLevel > previous
			stage, level, progress = clamped, nextLevel, math.clamp(nextProgress, 0, 1)
			if levelUp and active then
				pulseAt = os.clock()
				local look = looks[stage]
				Cosmos.sparks(pivot, ColorSequence.new(look.color, look.edge), 30, 18, 1.2)
				Cosmos.wave(
					pivot,
					ColorSequence.new(look.color, look.edge),
					3,
					look.radius * 1.15,
					0.95,
					0.58
				)
			end
		end,
		feed = function(from: Vector3, amount: number)
			Streams.feed(from, anchor.Position, looks[stage].color, amount, false)
		end,
		evolve = function(nextStage: number)
			stage = math.clamp(math.floor(nextStage), 1, #looks)
			dirty = true
			if not Cosmos.near(anchor.Position, 240) then
				return
			end
			local look = looks[stage]
			local color = ColorSequence.new(look.color:Lerp(Fx.white, 0.33), look.edge)
			local event = Fx.pivot("GalaxyEvolution", anchor.CFrame, Workspace)
			Debris:AddItem(event, 3.1)
			Cosmos.wave(
				event,
				color,
				look.radius * 0.75,
				1.1,
				0.48,
				0.65,
				CFrame.Angles(0.42, 0, 0.35)
			)
			task.delay(0.48, function()
				if not event.Parent or not pivot.Parent then
					return
				end
				pulseAt = os.clock()
				Cosmos.sparks(event, color, 88, 33, 1.8)
				Cosmos.wave(
					event,
					color,
					1.8,
					look.radius * 1.95,
					1.25,
					1.45,
					CFrame.Angles(0.22, 0, 0.21)
				)
				if not reduced then
					Cosmos.wave(
						event,
						color,
						2,
						look.radius * 1.56,
						1.37,
						0.81,
						CFrame.Angles(1.1, 0.4, 0)
					)
					local beam, tip = Cosmos.column(event, color, 12, Vector3.zero)
					tip.Position = Vector3.yAxis * 53
					Fx.tween(
						beam,
						TweenInfo.new(1.05, Enum.EasingStyle.Quad),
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
