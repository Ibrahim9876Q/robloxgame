--!strict
local Workspace = game:GetService("Workspace")

local Air = require(script.Parent.AuraAir)
local Fx = require(script.Parent.Primitives)
local Textures = require(script.Parent.Textures)

local Nebula = {}

local pink = Color3.fromRGB(255, 95, 209)
local violet = Color3.fromRGB(132, 64, 255)
local arc = math.pi * 2

type Step = (number) -> ()

local function filament(pivot: BasePart, steps: { Step }, phase: number, tint: ColorSequence)
	local anchors: { Attachment } = table.create(4)
	for i = 1, 4 do
		anchors[i] = Fx.attach(pivot, Vector3.zero)
	end
	for i = 1, 3 do
		local ribbon = Fx.beam(anchors[i], anchors[i + 1], tint, 0.58 - i * 0.085, 0.45 - i * 0.12)
		Textures.bind(ribbon, "ray")
		ribbon.TextureSpeed = 0
		ribbon.Segments = 9
		ribbon.LightEmission = 0.43
		ribbon.Brightness = 1.05
		ribbon.CurveSize0, ribbon.CurveSize1 = 1.8, 1.8
		ribbon.Transparency = NumberSequence.new(0.57, if i == 3 then 1 else 0.53)
	end
	table.insert(steps, function(t)
		for i, anchor in anchors do
			local along = (i - 1) / 3
			local a = t * 0.8 + phase + along * 1.65
			local radius = 3.85 + along * 4.6
			local cos, sin = math.cos(a), math.sin(a)
			local position = Vector3.new(
				cos * radius,
				4.05 + math.sin(a + 0.65) * (1.12 + along * 1.6),
				sin * radius
			)
			local tangent =
				Vector3.new(cos * 0.48 - sin, 0.34 * math.cos(a + 0.65), sin * 0.48 + cos)
			anchor.CFrame = CFrame.fromMatrix(position, tangent.Unit, Vector3.yAxis)
		end
	end)
end

function Nebula.build(pivot: BasePart, steps: { Step })
	filament(pivot, steps, 0, ColorSequence.new(Color3.fromRGB(255, 163, 225), violet))
	filament(pivot, steps, math.pi, ColorSequence.new(Color3.fromRGB(152, 141, 255), pink))
	for i = 1, 8 do
		local along = ((i - 1) % 4) / 3
		local phase = if i <= 4 then 0 else math.pi
		local palette = if i <= 4
			then ColorSequence.new(pink, violet)
			else ColorSequence.new(violet, pink)
		local anchor, wisp = Air.layer(
			pivot,
			if along > 0 and along < 1 then "nebula" else "wisp",
			palette,
			6,
			3.5 - 0.47 * along,
			1.35,
			1.15,
			0.48,
			Vector3.zero
		)
		anchor.Name = "Nebula Arm"
		wisp.LockedToPart = true
		wisp.RotSpeed = NumberRange.new(-16, 21)
		-- tuned by the lead in Studio against the user's "Stargazer" reference: the original
		-- 3.5-stud, 0.13-emission wisps were invisible; these engulf the player in a nebula
		wisp.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3.5),
			NumberSequenceKeypoint.new(0.5, 8),
			NumberSequenceKeypoint.new(1, 10),
		})
		wisp.Rate = 8
		wisp.LightEmission = 0.5
		wisp.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.5),
			NumberSequenceKeypoint.new(0.7, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		wisp.Brightness = 0.9
		table.insert(steps, function(t)
			local a = t * 0.8 + phase + along * 1.82
			local radius = 3.15 + along * 5.5
			anchor.Position = Vector3.new(
				math.cos(a) * radius,
				4.15 + math.sin(a + 0.65) * (1.15 + 1.8 * along),
				math.sin(a) * radius
			)
		end)
		Air.clearNearCamera(wisp, anchor, steps, 4.75)
	end

	for i = 1, 3 do
		local star = Air.layer(
			pivot,
			"star",
			ColorSequence.new(Fx.white, pink),
			11,
			0.4,
			1.6,
			1.45,
			0.15,
			Vector3.zero
		)
		Air.orbit(star, steps, 3 + 1.55 * i, 2.9 + i * 0.47, 0.8, i * arc / 3)
	end

	local center, glow = Air.layer(
		pivot,
		"glow",
		ColorSequence.new(Color3.fromRGB(255, 200, 249), pink),
		4,
		3.2,
		0.66,
		0,
		0.45,
		Vector3.zero
	)
	center.Name = "Nebula Core"
	glow.LockedToPart = true
	glow.LightEmission = 0.37
	glow.Brightness = 1.08
	local core = Fx.particles(
		center,
		Fx.spark,
		ColorSequence.new(Color3.fromRGB(255, 216, 246), pink),
		5,
		NumberRange.new(0.34, 0.48),
		NumberRange.new(0),
		NumberSequence.new(1.25, 0.16)
	)
	core.LockedToPart = true
	Textures.bind(core, "star")
	table.insert(steps, function()
		local camera = Workspace.CurrentCamera
		local away = if camera
			then pivot.Position - camera.CFrame.Position
			else -pivot.CFrame.LookVector
		local horizontal = Vector3.new(away.X, 0, away.Z)
		local direction = if horizontal.Magnitude > 0.01
			then horizontal.Unit
			else -pivot.CFrame.LookVector
		center.Position = pivot.CFrame:VectorToObjectSpace(direction * 2.85)
			+ Vector3.new(0, 5.35, 0)
	end)
	Air.clearNearCamera(glow, center, steps, 4.4)
end

return Nebula
