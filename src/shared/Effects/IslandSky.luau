--!strict
local Debris = game:GetService("Debris")

local BackdropMeshes = require(script.Parent.Atmosphere.BackdropMeshes)
local Cosmos = require(script.Parent.Cosmos)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)
local Motion = require(script.Parent.Motion)

local IslandSky = {}
local cyan = Color3.fromRGB(67, 222, 255)
local flame = Color3.fromRGB(255, 94, 24)
local purple = Color3.fromRGB(164, 57, 255)
local rng = Random.new()
local tau = math.pi * 2

local function projectile(
	parent: BasePart,
	origin: Vector3,
	travel: Vector3,
	color: Color3,
	falling: boolean,
	near: boolean
)
	local began = os.clock()
	local duration = if falling then 2.9 else 4.1
	local unit = travel.Unit
	local frame = CFrame.lookAt(origin, origin + unit)
	local size = if falling then 8.5 else 6.5
	local head = Fx.pivot(if falling then "MeteorFireball" else "SkyComet", frame, parent)
	local fadeHead = BackdropMeshes.glow(head, size, color:Lerp(Fx.white, 0.38), 1)
	local tail = Fx.attach(head, Vector3.new(0, 0, 60))
	local start = Fx.attach(head, Vector3.zero)
	local plume =
		Fx.beam(start, tail, ColorSequence.new(color, color:Lerp(purple, 0.35)), size * 2.5, 0.4)
	plume.Segments = 8
	plume.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.09),
		NumberSequenceKeypoint.new(0.33, 0.31),
		NumberSequenceKeypoint.new(1, 1),
	})
	local spine = Fx.beam(start, tail, ColorSequence.new(Fx.white, color), size * 0.8, 0.1)
	spine.Transparency = NumberSequence.new(0.03, 1)
	if near then
		Cosmos.trail(head, ColorSequence.new(color, color:Lerp(cyan, 0.47)), size * 2.6, 0.83)
		local cinders = Fx.particles(
			head,
			if falling then Fx.fire else Fx.spark,
			ColorSequence.new(color, Fx.white),
			16,
			NumberRange.new(0.38, 0.75),
			NumberRange.new(4, 12),
			NumberSequence.new(size * 0.43, 0)
		)
		cinders.EmissionDirection = Enum.NormalId.Back
		cinders.SpreadAngle = Vector2.new(45, 45)
	end
	Debris:AddItem(head, duration + 0.12)
	Motion.watch(head, if near then 35 else 18, function(t)
		local p = math.clamp((t - began) / duration, 0, 1)
		local position = origin + travel * (if falling then p ^ 1.45 else p)
		head.CFrame = CFrame.lookAt(position, position + unit)
		local exposure = math.min(p * 10, (1 - p) * 14, 1)
		plume.Width0, spine.Width0 = size * 2.5 * exposure, size * 0.8 * exposure
		fadeHead(1 - exposure * 0.97)
		tail.Position = Vector3.new(
			math.sin(p * 19) * 6,
			math.cos(p * 15) * 5,
			exposure * (if falling then 67 else 90)
		)
	end)
end

local function storm(
	pivot: BasePart,
	color: Color3,
	index: number,
	reduced: boolean
): (number, boolean) -> ()
	local orb = Fx.pivot("StormOrb", pivot.CFrame, pivot)
	BackdropMeshes.glow(orb, if index == 1 then 9.5 else 6.1, color:Lerp(Fx.white, 0.12), 0.04)
	local glow = Fx.pivot("IonShell", pivot.CFrame, pivot)
	BackdropMeshes.glow(glow, if index == 1 then 13 else 9.4, color, 0.72)
	local center = Fx.attach(orb, Vector3.zero)
	local tip = Fx.attach(orb, Vector3.zero)
	local flare = Fx.beam(center, tip, ColorSequence.new(color, Fx.white), 4.4, 0.55)
	flare.Transparency = NumberSequence.new(0.66, 0.05)
	local ring = Geometry.circle(orb, ColorSequence.new(color, cyan), 4, 0.77, 0.78, 0.93)
	local bolts: { Geometry.Bolt } = {}
	for i = 1, if reduced then 1 else 3 do
		bolts[i] = Geometry.bolt(
			orb,
			ColorSequence.new(color:Lerp(Fx.white, 0.39), color),
			4,
			if index == 1 then 0.96 else 0.78
		)
		for _, beam in bolts[i].strokes do
			beam.Brightness = 1.05
		end
	end
	local dust = Fx.particles(
		orb,
		Fx.spark,
		ColorSequence.new(color, Fx.white),
		0,
		NumberRange.new(0.65, 1.4),
		NumberRange.new(7, 13),
		NumberSequence.new(1.1, 0.1)
	)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Rate = 13
	local nextStrike = 0
	return function(t, near)
		local a = t * (if index == 1 then 0.43 else -0.52) + index * 2.07
		local r = if index == 1 then 36 else 59
		local p = pivot.Position
			+ Vector3.new(
				math.cos(a) * r,
				38 + (index - 1) * 19 + math.sin(t * 1.3 + index) * 9,
				math.sin(a) * r
			)
		local attitude = CFrame.Angles(t * 0.7, t * 0.45, 0.28)
		orb.CFrame = CFrame.new(p) * attitude
		glow.CFrame = CFrame.new(p)
		flare.Width0 = 3.3 + 1.5 * math.sin(t * 8 + index)
		tip.Position = Vector3.new(-11, 5, 9)
		Geometry.resize(ring, if index == 1 then 9.3 else 5.6, -t, CFrame.identity)
		dust.Enabled = near and not reduced
		if t < nextStrike then
			return
		end
		nextStrike = t + (if near then 0.1 else 0.22)
		for i, bolt in bolts do
			local az = a + (i - 1) * tau / #bolts + rng:NextNumber(-0.48, 0.48)
			local ray = Vector3.new(math.cos(az) * 14, rng:NextNumber(-14, 11), math.sin(az) * 14)
			Geometry.strike(bolt, -ray * 0.17, ray, 2.9, rng)
		end
	end
end

local function containment(
	pivot: BasePart,
	color: Color3,
	radius: number,
	reduced: boolean
): (number, boolean) -> ()
	local site = Fx.pivot("IslandContainment", pivot.CFrame, pivot)
	local colors = ColorSequence.new(color, color:Lerp(Fx.white, 0.38))
	local rim = Geometry.circle(site, colors, 4, 1, 0.70, 0.9)
	local tracks = Geometry.circle(site, colors, 8, 0.47, 0.54, 0.86)
	Geometry.resize(rim, radius, 0, CFrame.identity)
	local ribs: { Geometry.Circle } = {}
	for i = 1, if reduced then 2 else 3 do
		ribs[i] = Cosmos.arc(site, colors, 0.5, 0.79)
	end
	local crown, tip = Cosmos.column(site, ColorSequence.new(color, cyan), 5.2, Vector3.zero)
	tip.Position = Vector3.yAxis * (radius * 1.68)
	local lights = Fx.light(site, color, 44, 2.1)
	local dust = Fx.particles(
		site,
		Fx.spark,
		colors,
		0,
		NumberRange.new(1.1, 2.25),
		NumberRange.new(3, 9),
		NumberSequence.new(1.12, 0)
	)
	dust.Rate = 16
	dust.SpreadAngle = Vector2.new(76, 76)
	return function(t, near)
		Geometry.resize(tracks, radius * 1.14, t * 0.43, CFrame.new(0, 0.55, 0))
		for i, arc in ribs do
			local a = t * 0.34 + (i - 1) * math.pi / #ribs
			Cosmos.sweep(
				arc,
				radius,
				0,
				CFrame.Angles(0, a, 0) * CFrame.Angles(-math.pi * 0.5, 0, 0),
				0.95 + 0.21 * math.sin(t * 3 + i)
			)
		end
		crown.Width0 = 3.7 + math.sin(t * 3) * 1.65
		lights.Enabled, dust.Enabled = near and not reduced, near and not reduced
		lights.Brightness = 2.5 + 1.35 * math.sin(t * 1.72)
	end
end

function IslandSky.build(anchor: BasePart, color: Color3, reduced: boolean): Part
	local hub = anchor.Name == "pale_hollow"
	local floor = anchor.Position - Vector3.yAxis * (if hub then 27 else 26.7)
	local pivot = Fx.pivot("SkySpectacle", CFrame.new(floor), anchor)
	local accent = color:Lerp(cyan, if hub then 0.29 else 0.11)
	local h, s, v = accent:ToHSV()
	accent = Color3.fromHSV(h, math.max(s, if hub then 0.37 else 0.72), v * 0.89)
	local primary = storm(pivot, accent, 1, reduced)
	local secondary = if reduced or hub
		then nil
		else storm(pivot, color:Lerp(purple, 0.21), 2, reduced)
	local shield = if hub or anchor.Name == "starfall_isle"
		then nil
		else containment(pivot, accent, 19, reduced)
	local seed = anchor.Position.X * 0.021 + anchor.Position.Z * 0.043
	local started = os.clock()
	local nextScan, nextUpdate = 0, 0
	local nextComet, nextMeteor = started + 0.65 + (seed % 2), started + 2.25 + (seed % 2.6)
	local near = false
	Motion.watch(pivot, if reduced then 13 else 26, function(t)
		if t >= nextScan then
			nextScan = t + 0.37
			near = Cosmos.near(floor, 175)
		end
		if t < nextUpdate then
			return
		end
		nextUpdate = t + (if near then 0 else 0.083)
		primary(t + seed, near)
		if secondary then
			secondary(t + seed, near)
		end
		if shield then
			shield(t + seed, near)
		end
		if t >= nextComet then
			nextComet = t + (if reduced then 14 else 8.6) + (seed % 2.2)
			local elevation = if hub then 79 else 91 + (seed % 19)
			projectile(
				pivot,
				floor + Vector3.new(-128, elevation, -72 - (seed % 58)),
				Vector3.new(271, -39, 95),
				accent,
				false,
				near and not reduced
			)
		end
		if not reduced and t >= nextMeteor then
			nextMeteor = t + 9.9 + (seed % 2.9)
			local side = if seed % 2 > 1 then -1 else 1
			projectile(
				pivot,
				floor + Vector3.new(side * 98, 88, -30 + (seed % 60)),
				Vector3.new(side * 44, -167, -44),
				flame,
				true,
				near
			)
		end
	end)
	return pivot
end

return IslandSky
