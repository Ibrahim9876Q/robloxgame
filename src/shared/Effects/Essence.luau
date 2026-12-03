--!strict
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(script.Parent.Parent.Config)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Textures = require(script.Parent.Textures)

local Essence = {}

local MAX_FLIGHTS = 24
local MAX_LIGHTS = 4
local MAX_SPARKS = 80
local MAX_ORNAMENTS = 20
local FLIGHT_TIME = 0.27
local coreSize = Vector3.new(1.32, 1.43, 1.32)
local flightCount = 0
local lightCount = 0
local ornamentCount = 0
local sparkCount = 0

type Visual = {
	tier: number,
	color: Color3,
	accent: Color3,
	core: BasePart,
	tip: BasePart,
	flame: ParticleEmitter,
	detail: BasePart?,
	collecting: boolean,
}

local visuals = setmetatable({} :: { [Model]: Visual }, { __mode = "k" })

local function flameColor(v: Visual): ColorSequence
	if v.tier == 9 then
		return Fx.rainbow
	end
	return ColorSequence.new(
		v.color:Lerp(Fx.white, 0.42),
		if v.tier == 8 then v.color else v.accent
	)
end

local function decorate(model: Model, v: Visual)
	local pivot = Fx.pivot("FlameDetail", v.core.CFrame, model)
	v.detail = pivot

	local glow = Fx.particles(
		Fx.attach(pivot, Vector3.new(0, 0.37, 0)),
		Fx.soft,
		ColorSequence.new(v.color),
		5,
		NumberRange.new(0.44, 0.63),
		NumberRange.new(0),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3.25),
			NumberSequenceKeypoint.new(0.46, 4.65),
			NumberSequenceKeypoint.new(1, 3.75),
		})
	)
	Textures.bind(glow, "glow")
	glow.LockedToPart = true
	glow.LightEmission = 1
	glow.Brightness = 0.88
	glow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.53),
		NumberSequenceKeypoint.new(0.76, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	if sparkCount < MAX_SPARKS then
		sparkCount += 1
		local sparks = Fx.particles(
			Fx.attach(pivot, Vector3.new(0, 0.68, 0)),
			Fx.spark,
			flameColor(v),
			6,
			NumberRange.new(0.42, 0.94),
			NumberRange.new(1.8, 3.5),
			NumberSequence.new(0.39, 0.025)
		)
		Textures.bind(sparks, "star")
		sparks.Acceleration = Vector3.new(0, 1.6, 0)
		sparks.SpreadAngle = Vector2.new(34, 34)
		pivot.Destroying:Once(function()
			sparkCount -= 1
		end)
	end
	if lightCount < MAX_LIGHTS then
		lightCount += 1
		local lamp = Fx.attach(pivot, Vector3.new(0, -0.18, 0))
		Fx.light(lamp, v.color, 8.5, 1.35)
		pivot.Destroying:Once(function()
			lightCount -= 1
		end)
	end

	if v.tier < 3 or ornamentCount >= MAX_ORNAMENTS then
		return
	end

	ornamentCount += 1
	pivot.Destroying:Once(function()
		ornamentCount -= 1
	end)
	local orbitalCount = if v.tier >= 6 then 2 else 1
	local orbits: { Attachment } = table.create(orbitalCount)
	for i = 1, orbitalCount do
		local mote = Fx.attach(pivot, Vector3.zero)
		orbits[i] = mote
		local dust = Fx.particles(
			mote,
			Fx.spark,
			flameColor(v),
			6,
			NumberRange.new(0.21, 0.36),
			NumberRange.new(0.08),
			NumberSequence.new(0.32, 0.02)
		)
		dust.Drag = 2
	end

	if v.tier >= 5 then
		local ring = Geometry.circle(pivot, flameColor(v), 4, 1, 0.075, 0.76)
		Geometry.resize(ring, 1.47, 0, CFrame.new(0, -0.27, 0) * CFrame.Angles(0.14, 0, 0.14))
	end
	if v.tier >= 6 then
		local center = Fx.attach(pivot, Vector3.zero)
		for i = 1, 3 do
			local angle = i * math.pi * 2 / 3
			local tip =
				Fx.attach(pivot, Vector3.new(math.cos(angle) * 1.25, 2.55, math.sin(angle) * 1.25))
			local ray = Fx.beam(center, tip, flameColor(v), 0.29, 0.025)
			Textures.bind(ray, "ray")
			ray.Transparency = NumberSequence.new(0.55, 1)
		end
	end

	local phase = math.random() * 6
	Motion.watch(pivot, 20, function(now)
		local t = now * 3.4 + phase
		for i, orbit in orbits do
			local a = t + math.pi * (i - 1)
			orbit.Position =
				Vector3.new(1.49 * math.cos(a), 0.48 * math.sin(a * 1.5), 1.49 * math.sin(a))
		end
		if v.tier == 9 then
			local hue = (now * 0.22 + phase) % 1
			v.core.Color = Color3.fromHSV(hue, 0.68, 1)
			v.tip.Color = v.core.Color
		end
	end)
end

function Essence.create(tier: number): Model
	assert(RunService:IsClient(), "Effects.Essence.create is client-only")
	local def = Config.EssenceTiers[tier] or Config.EssenceTiers[1]
	local model = Instance.new("Model")
	model.Name = def.name .. " Essence"
	local baseColor = if def.index == 8 then def.accent else def.color
	local core = Fx.part("EssenceCore", coreSize, CFrame.identity, baseColor, 0)
	core.Shape = Enum.PartType.Ball
	core.Parent = model
	model.PrimaryPart = core
	local tip = Fx.part(
		"EssenceTip",
		Vector3.new(0.79, 2.09, 0.79),
		CFrame.new(0.076, 0.51, 0) * CFrame.Angles(0.08, 0, -0.14),
		baseColor,
		0
	)
	tip.Shape = Enum.PartType.Ball
	tip.Parent = model

	local plume = Fx.attach(core, Vector3.new(0.035, 0.51, 0))
	local flame = Fx.particles(
		plume,
		Fx.fire,
		ColorSequence.new(if def.index == 8 then def.color else baseColor, def.color),
		8,
		NumberRange.new(0.4, 0.65),
		NumberRange.new(1.8, 2.35),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.62),
			NumberSequenceKeypoint.new(0.33, 1.19),
			NumberSequenceKeypoint.new(1, 0.06),
		})
	)
	flame.LockedToPart = true
	flame.Rotation = NumberRange.new(-12, 12)
	flame.RotSpeed = NumberRange.new(-22, 22)
	flame.SpreadAngle = Vector2.new(12, 12)
	flame.Acceleration = Vector3.new(0.81, 1.15, 0)
	flame.LightEmission = 1
	local v: Visual = {
		tier = def.index,
		color = def.color,
		accent = def.accent,
		core = core,
		tip = tip,
		flame = flame,
		collecting = false,
	}
	visuals[model] = v
	if not Motion.isReduced() then
		decorate(model, v)
	else
		flame.Rate = 4
	end
	return model
end

function Essence.setDetail(model: Model, level: "high" | "low")
	local v = visuals[model]
	if not v or v.collecting then
		return
	end
	if level == "high" then
		v.flame.Rate = 8
		if not v.detail then
			decorate(model, v)
		end
	else
		local detail = v.detail
		if detail then
			detail:Destroy()
			v.detail = nil
			v.core.Color = if v.tier == 8 then v.accent else v.color
			v.tip.Color = v.core.Color
		end
		v.flame.Rate = 4
	end
end

local function impact(parent: Instance, position: Vector3, color: ColorSequence, reduced: boolean)
	local pivot = Fx.pivot("EssenceCatch", CFrame.new(position), parent)
	local burst = Fx.particles(
		pivot,
		Fx.spark,
		color,
		0,
		NumberRange.new(0.17, 0.35),
		NumberRange.new(2.8, 8.5),
		NumberSequence.new(0.27, 0.02)
	)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Drag = 4
	burst:Emit(if reduced then 3 else 9)
	Debris:AddItem(pivot, 0.4)
end

function Essence.collect(model: Model, target: BasePart?)
	local v = visuals[model]
	local parent = model.Parent
	if not v or not parent or not RunService:IsClient() then
		model:Destroy()
		return
	end
	if v.collecting then
		return
	end
	if flightCount >= MAX_FLIGHTS then
		model:Destroy()
		return
	end
	Essence.setDetail(model, "low")
	v.collecting = true
	flightCount += 1
	model.Destroying:Once(function()
		flightCount -= 1
	end)
	local reduced = Motion.isReduced()
	local color = flameColor(v)
	if not target then
		impact(parent, v.core.Position, color, reduced)
		model:Destroy()
		return
	end

	v.flame.Enabled = false
	local top = Fx.attach(v.core, Vector3.new(0, 0.62, 0))
	local bottom = Fx.attach(v.core, Vector3.new(0, -0.55, 0))
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = color
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = if reduced then 0.08 else 0.17
	trail.MaxLength = 8
	trail.MinLength = 0.04
	trail.WidthScale = NumberSequence.new(0.85, 0)
	trail.Transparency = NumberSequence.new(if reduced then 0.45 else 0.12, 1)
	trail.Parent = v.core
	Textures.bind(trail, "ray")

	local start = v.core.Position
	local finish = target.Position
	local now = os.clock()
	local initialScale = model:GetScale()
	Motion.watch(model, 60, function(time)
		local progress = math.min((time - now) / FLIGHT_TIME, 1)
		if target.Parent then
			finish = target.Position
		end
		local travel = progress * progress * (2.2 - 1.2 * progress)
		local lift = math.sin(progress * math.pi) * 0.64
		model:PivotTo(CFrame.new(start:Lerp(finish, travel) + Vector3.new(0, lift, 0)))
		model:ScaleTo(initialScale * (1 - progress * 0.86))
		if progress == 1 then
			impact(parent, finish, color, reduced)
			model:Destroy()
		end
	end)
end

return Essence
