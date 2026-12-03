--!strict
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Config = require(script.Parent.Parent.Config)
local Types = require(script.Parent.Parent.Types)
local EssenceIdle = require(script.Parent.EssenceIdle)
local FlameBody = require(script.Parent.FlameBody)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)
local Textures = require(script.Parent.Textures)

local Essence = {}

local MAX_FLIGHTS = 24
local MAX_LIGHTS = 4
local MAX_ORNAMENTS = 20
local FLIGHT_TIME = 0.27
local TIP_RATE = 4.3
local LOW_TIP_RATE = 1.7
local flightCount = 0
local lightCount = 0
local ornamentCount = 0

type Visual = {
	definition: Types.EssenceTierDef,
	tier: number,
	color: Color3,
	accent: Color3,
	core: BasePart,
	body: FlameBody.Body,
	flame: ParticleEmitter,
	detail: BasePart?,
	born: number,
	offeredShine: boolean,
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
	local pivot = Fx.pivot("FlameDetail", model:GetPivot(), model)
	v.detail = pivot

	local tint = if v.tier == 1 then v.accent else v.color
	EssenceIdle.start(model, pivot, v.flame, tint, flameColor(v), v.born, not v.offeredShine)
	v.offeredShine = true
	if lightCount < MAX_LIGHTS then
		lightCount += 1
		local lamp = Fx.attach(pivot, Vector3.new(0, -0.18, 0))
		Fx.light(lamp, v.color, 6.2, 0.55)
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
			NumberSequence.new(0.23, 0.02)
		)
		dust.Drag = 2
	end

	if v.tier >= 5 then
		local ring = Geometry.circle(pivot, flameColor(v), 4, 1, 0.05, 0.59)
		Geometry.resize(ring, 1.16, 0, CFrame.new(0, -0.30, 0) * CFrame.Angles(0.14, 0, 0.14))
	end
	if v.tier >= 6 then
		local center = Fx.attach(pivot, Vector3.zero)
		for i = 1, 3 do
			local angle = i * math.pi * 2 / 3
			local tip =
				Fx.attach(pivot, Vector3.new(math.cos(angle) * 1.25, 2.55, math.sin(angle) * 1.25))
			local ray = Fx.beam(center, tip, flameColor(v), 0.29, 0.025)
			Textures.bind(ray, "ray")
			ray.Transparency = NumberSequence.new(0.76, 1)
		end
	end

	local phase = math.random() * 6
	Motion.watch(pivot, 20, function(now)
		local t = now * 3.4 + phase
		for i, orbit in orbits do
			local a = t + math.pi * (i - 1)
			orbit.Position =
				Vector3.new(1.21 * math.cos(a), 0.52 * math.sin(a * 1.5), 1.21 * math.sin(a))
		end
		if v.tier == 9 then
			local hue = (now * 0.22 + phase) % 1
			FlameBody.applyColors(v.body, v.definition, Color3.fromHSV(hue, 0.67, 1))
		end
	end)
end

function Essence.create(tier: number): Model
	assert(RunService:IsClient(), "Effects.Essence.create is client-only")
	local def = Config.EssenceTiers[tier] or Config.EssenceTiers[1]
	local model = Instance.new("Model")
	model.Name = def.name .. " Essence"
	local body = FlameBody.create(model, def)
	local core = body.shell

	local plume = Fx.attach(core, core.CFrame:PointToObjectSpace(Vector3.new(0.14, 1.74, 0)))
	local tipColor = if def.index == 1 then def.accent else def.color
	local flame = Fx.particles(
		plume,
		Fx.spark,
		if def.index == 9 then Fx.rainbow else ColorSequence.new(tipColor, def.accent),
		TIP_RATE,
		NumberRange.new(0.55, 0.75),
		NumberRange.new(1.15, 1.65),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.24),
			NumberSequenceKeypoint.new(0.24, 0.33),
			NumberSequenceKeypoint.new(0.71, 0.18),
			NumberSequenceKeypoint.new(1, 0.04),
		})
	)
	Textures.bind(flame, "star")
	flame.Name = "TipSparks"
	flame.RotSpeed = NumberRange.new(-85, 85)
	flame.SpreadAngle = Vector2.new(19, 19)
	flame.Acceleration = Vector3.new(0.52, 1.05, 0)
	flame.LightEmission = 0.78
	flame.Brightness = 1.12
	flame.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.20),
		NumberSequenceKeypoint.new(0.24, 0.13),
		NumberSequenceKeypoint.new(0.7, 0.34),
		NumberSequenceKeypoint.new(1, 1),
	})
	local v: Visual = {
		definition = def,
		tier = def.index,
		color = def.color,
		accent = def.accent,
		core = core,
		body = body,
		flame = flame,
		born = os.clock(),
		offeredShine = false,
		collecting = false,
	}
	visuals[model] = v
	if not Motion.isReduced() then
		decorate(model, v)
	else
		flame.Rate = LOW_TIP_RATE
	end
	return model
end

function Essence.setDetail(model: Model, level: "high" | "low")
	local v = visuals[model]
	if not v or v.collecting then
		return
	end
	if level == "high" then
		v.flame.Rate = TIP_RATE
		if not v.detail then
			decorate(model, v)
		end
	else
		local detail = v.detail
		if detail then
			detail:Destroy()
			v.detail = nil
			FlameBody.applyColors(v.body, v.definition, nil)
		end
		v.flame.Rate = LOW_TIP_RATE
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
