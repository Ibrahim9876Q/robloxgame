--!strict
local Workspace = game:GetService("Workspace")

local Air = require(script.Parent.AuraAir)
local Fx = require(script.Parent.Primitives)
local Geometry = require(script.Parent.Geometry)

local Void = {}

type Step = (number) -> ()
type Link = { top: Attachment, bottom: Attachment }
type Claw = { radial: Vector3, hook: Vector3, talon: Beam, faded: boolean }

local arc = math.pi * 2
local dark = Color3.fromRGB(9, 8, 22)
local teal = Color3.fromRGB(38, 239, 221)
local blue = Color3.fromRGB(32, 75, 190)
local pale = Color3.fromRGB(182, 255, 255)
local solid = NumberSequence.new(0.025)
local translucent = NumberSequence.new(0.73)

local function node(pivot: BasePart, position: Vector3, tangent: Vector3): Attachment
	local anchor = Fx.attach(pivot, position)
	local along = tangent.Unit
	local up = if math.abs(along.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis
	anchor.CFrame = CFrame.lookAlong(position, along, up) * CFrame.Angles(0, math.pi * 0.5, 0)
	return anchor
end

local function claw(pivot: BasePart, angle: number, height: number): Claw
	local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local side = Vector3.new(-radial.Z, 0, radial.X)
	local base = radial * 8.9 + Vector3.yAxis * 0.08
	local tip = radial * 4.5 + Vector3.yAxis * (height * 0.66) + side * 1.15
	local rise = (Vector3.yAxis - radial * 0.12 - side * 0.28).Unit * (height * 1.53)
	local curl = (-Vector3.yAxis - radial * 0.18 + side * 0.24).Unit * (height * 0.8)
	local talon = Fx.beam(
		node(pivot, base, rise),
		node(pivot, tip, curl),
		ColorSequence.new(dark),
		1.75,
		0.015
	)
	talon.Name = "Void Claw"
	talon.CurveSize0, talon.CurveSize1 = rise.Magnitude, curl.Magnitude
	talon.LightEmission = 0
	talon.Transparency = solid
	talon.Segments = 22
	local bevel = Fx.beam(
		node(pivot, base + side * 0.74 - radial * 0.09, rise),
		node(pivot, tip - radial * 0.09, curl),
		ColorSequence.new(blue, teal),
		0.10,
		0.026
	)
	bevel.CurveSize0, bevel.CurveSize1 = rise.Magnitude, curl.Magnitude
	bevel.Transparency = NumberSequence.new(0.49, 0.25)
	bevel.Segments = 22
	-- Place the first link on the cubic curve near the hook instead of on its tip.
	local u, v = 0.72, 0.28
	local hook = base * v ^ 3
		+ (base + rise) * (3 * v ^ 2 * u)
		+ (tip - curl) * (3 * v * u ^ 2)
		+ tip * u ^ 3
	return { radial = radial, hook = hook, talon = talon, faded = false }
end

local function chain(pivot: BasePart): { Link }
	local links: { Link } = table.create(7)
	for i = 1, 7 do
		local top, bottom = Fx.attach(pivot, Vector3.zero), Fx.attach(pivot, Vector3.zero)
		local metallic = ColorSequence.new(pale, Color3.fromRGB(30, 161, 175))
		local fore = Fx.beam(top, bottom, metallic, 0.055, 0.055)
		local back = Fx.beam(top, bottom, metallic, 0.055, 0.055)
		fore.Name, back.Name = "Orb Chain Link", "Orb Chain Link"
		fore.Segments, back.Segments = 5, 5
		fore.CurveSize0, fore.CurveSize1 = 0.27, 0.27
		back.CurveSize0, back.CurveSize1 = -0.27, -0.27
		fore.Transparency = NumberSequence.new(0.12)
		back.Transparency = NumberSequence.new(0.23)
		links[i] = { top = top, bottom = bottom }
	end
	return links
end

local function hang(links: { Link }, from: Vector3, to: Vector3, sway: number)
	local delta = to - from
	local cross = Vector3.new(delta.Z, 0, -delta.X).Unit
	local reach = delta.Magnitude / #links * 0.585
	for i, link in links do
		local progress = (i - 0.5) / #links
		local y = math.sin(progress * math.pi)
		local center = from:Lerp(to, progress) + (-Vector3.yAxis * 1.02 + cross * sway) * y
		local along = (delta - Vector3.yAxis * (math.pi * math.cos(progress * math.pi))).Unit
		local side = if i % 2 == 0 then cross else along:Cross(cross).Unit
		link.top.CFrame = CFrame.fromMatrix(center - along * reach, side, along)
		link.bottom.CFrame = CFrame.fromMatrix(center + along * reach, -side, along)
	end
end

local function orbAndClaws(pivot: BasePart, steps: { Step })
	local orb =
		Fx.part("Abyssal Orb", Vector3.one * 1.42, pivot.CFrame, Color3.fromRGB(72, 228, 255), 0.1)
	orb.Shape = Enum.PartType.Ball
	orb.Parent = pivot
	local shell = Fx.part("Abyssal Orb Shell", Vector3.one * 2.15, pivot.CFrame, teal, 0.64)
	shell.Shape = Enum.PartType.Ball
	shell.Parent = pivot
	local cyan = ColorSequence.new(pale, teal)
	local halo, glow = Air.layer(pivot, "glow", cyan, 6, 3.25, 0.62, 0, 0.36, Vector3.zero)
	glow.LockedToPart = true
	glow.LightEmission = 0.62
	local stars = Air.layer(pivot, "star", cyan, 11, 0.56, 0.79, 1.65, 0.14, Vector3.zero)
	local band = Geometry.circle(pivot, cyan, 4, 1, 0.12, 0.83)
	local claws: { Claw } = table.create(5)
	local chains: { { Link } } = table.create(5)
	for i = 1, 5 do
		local angle = (i - 1) * arc / 5 + 0.94
		claws[i] = claw(pivot, angle, if i % 2 == 0 then 9.2 else 7.8)
		chains[i] = chain(pivot)
	end
	local nextChain = 0
	table.insert(steps, function(t)
		local a = t * 0.78
		local position =
			Vector3.new(0.82 * math.cos(a), 8.4 + 0.42 * math.sin(t * 1.5), 0.82 * math.sin(a))
		orb.CFrame = pivot.CFrame * CFrame.new(position)
		shell.CFrame = orb.CFrame
		halo.Position, stars.Position = position, position
		Geometry.resize(
			band,
			1.42,
			t * 1.6,
			CFrame.new(position) * CFrame.Angles(0.37, t * 0.4, -0.55)
		)
		if t >= nextChain then
			nextChain = t + 0.065
			local camera = Workspace.CurrentCamera
			local view = if camera
				then pivot.CFrame:PointToObjectSpace(camera.CFrame.Position)
				else Vector3.zero
			local flat = Vector3.new(view.X, 0, view.Z)
			local toward = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zero
			for i, links in chains do
				local limb = claws[i]
				hang(links, limb.hook, position, 0.4 * math.sin(t * 1.4 + i))
				local faded = limb.radial:Dot(toward) > (if limb.faded then 0.94 else 0.97)
				if faded ~= limb.faded then
					limb.faded = faded
					limb.talon.Transparency = if faded then translucent else solid
				end
			end
		end
	end)
	Air.clearNearCamera(glow, halo, steps, 3.7)
end

local function spiralPoint(progress: number, angle: number, lift: number): (Vector3, Vector3)
	local radius = 1.22 + progress * 9.55
	local phase = angle + progress * arc * 0.87
	local y = 0.28 + lift * (1 - progress) ^ 1.7
	local sin, cos = math.sin(phase), math.cos(phase)
	local tangent = Vector3.new(
		9.55 * cos - radius * arc * 0.87 * sin,
		-1.7 * lift * (1 - progress) ^ 0.7,
		9.55 * sin + radius * arc * 0.87 * cos
	)
	return Vector3.new(cos * radius, y, sin * radius), tangent
end

local function spiral(pivot: BasePart, steps: { Step }, phase: number)
	local points: { Attachment } = table.create(8)
	local gradients: { Beam } = table.create(7)
	local bands: { Beam } = table.create(7)
	for i = 1, 8 do
		points[i] = Fx.attach(pivot, Vector3.zero)
	end
	for i = 1, 7 do
		local p = i / 7
		local first, last = points[i], points[i + 1]
		local tip = teal:Lerp(blue, p * 0.62)
		local tint = ColorSequence.new(tip:Lerp(pale, (1 - p) * 0.58), tip)
		local width = 0.28 + math.sin(p * math.pi) * 0.42
		local glow = Fx.beam(first, last, tint, width, if i == 7 then 0.08 else width)
		glow.Brightness = 0.95
		glow.Transparency = NumberSequence.new(0.64, if i == 7 then 0.95 else 0.64)
		local band = Fx.beam(first, last, tint, 0.11, if i == 7 then 0.01 else 0.11)
		band.Brightness = 1.04
		band.Transparency = NumberSequence.new(0.16, if i == 7 then 0.92 else 0.16)
		gradients[i], bands[i] = glow, band
	end
	local mist, wisp = Air.layer(
		pivot,
		"wisp",
		ColorSequence.new(teal, blue),
		12,
		2.75,
		1.1,
		1.2,
		0.23,
		Vector3.zero
	)
	wisp.Acceleration = Vector3.new(0, 0.68, 0)
	wisp.RotSpeed = NumberRange.new(-24, 32)
	table.insert(steps, function(t)
		local angle = phase - t * 0.62
		local lift = 3.2 + 0.57 * math.sin(t * 1.8 + phase)
		for i, point in points do
			local position, tangent = spiralPoint((i - 1) / 7, angle, lift)
			point.CFrame = CFrame.fromMatrix(position, tangent.Unit, Vector3.yAxis)
			local handle = tangent.Magnitude / 21
			local glow, band = gradients[i], bands[i]
			if glow and band then
				glow.CurveSize0, band.CurveSize0 = handle, handle
			end
			if i > 1 then
				gradients[i - 1].CurveSize1, bands[i - 1].CurveSize1 = handle, handle
			end
		end
		local drift = 0.15 + 0.68 * (1 - (t * 0.34 + phase / arc) % 1)
		mist.Position = spiralPoint(drift, angle, lift)
	end)
	Air.clearNearCamera(wisp, mist, steps, 4.5)
end

function Void.build(pivot: BasePart, steps: { Step })
	for i = 1, 3 do
		spiral(pivot, steps, i * arc / 3)
	end
	orbAndClaws(pivot, steps)
end

return Void
