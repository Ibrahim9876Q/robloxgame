--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Primitives)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)

local Screen = {}

local reveal: ScreenGui?
local flashGui: ScreenGui?
local rng = Random.new()
local night = Color3.fromRGB(9, 7, 21)
local rush = TweenInfo.new(0.47, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local titlePop = TweenInfo.new(0.54, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function playerGui(): PlayerGui?
	local player = Players.LocalPlayer
	return if RunService:IsClient() and player
		then player:FindFirstChildOfClass("PlayerGui")
		else nil
end

local function overlay(parent: PlayerGui, name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = order
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	return gui
end

local function frame(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	color: Color3,
	transparency: number
): Frame
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Size = size
	panel.Position = position
	panel.BorderSizePixel = 0
	panel.BackgroundColor3 = color
	panel.BackgroundTransparency = transparency
	panel.Parent = parent
	return panel
end

local function label(
	parent: Instance,
	text: string,
	position: UDim2,
	size: UDim2,
	font: Enum.Font,
	max: number
): TextLabel
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = position
	title.Size = size
	title.BackgroundTransparency = 1
	title.Font = font
	title.Text = text
	title.TextColor3 = Fx.white
	title.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = 8
	constraint.MaxTextSize = max
	constraint.Parent = title
	title.Parent = parent
	return title
end

function Screen.flash(color: Color3, intensity: number)
	local parent = playerGui()
	if not parent or intensity ~= intensity then
		return
	end
	local magnitude = math.clamp(intensity, 0, 1)
	if magnitude == 0 then
		return
	end
	local previous = flashGui
	if previous then
		previous:Destroy()
	end
	local gui = overlay(parent, "EssenceFlash", 90)
	flashGui = gui
	local reduced = Motion.isReduced()
	local panel = frame(
		gui,
		UDim2.fromScale(1, 1),
		UDim2.fromScale(0.5, 0.5),
		color,
		1 - magnitude * (if reduced then 0.23 else 0.73)
	)
	local fade = Fx.tween(
		panel,
		TweenInfo.new(
			if reduced then 0.23 else 0.42,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{ BackgroundTransparency = 1 }
	)
	fade.Completed:Once(function()
		if flashGui == gui then
			flashGui = nil
		end
		gui:Destroy()
	end)
end

local function rays(parent: Instance, color: Color3, accent: Color3, amount: number)
	local carrier = frame(parent, UDim2.fromScale(2.7, 2.7), UDim2.fromScale(0.5, 0.5), color, 1)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = carrier
	local masks = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.22),
		NumberSequenceKeypoint.new(0.46, 0.65),
		NumberSequenceKeypoint.new(0.78, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	})
	for i = 1, amount do
		local axis = frame(carrier, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Fx.white, 1)
		axis.Rotation = 360 * i / amount + rng:NextNumber(-5, 5)
		local ray = frame(
			axis,
			UDim2.fromScale(0.48, rng:NextNumber(0.004, 0.023)),
			UDim2.fromScale(0.74, 0.5),
			color,
			rng:NextNumber(0.23, 0.48)
		)
		local gradient = Fx.gradient(ray, accent, color)
		gradient.Transparency = masks
	end
	carrier.Rotation = -24
	Fx.tween(carrier, TweenInfo.new(3, Enum.EasingStyle.Linear), { Rotation = 46 })
end

local function dust(parent: Instance, primary: Color3, secondary: Color3)
	for i = 1, 27 do
		local angle = i * 2.39996
		local radius = rng:NextNumber(0.23, 0.77)
		local spec = frame(
			parent,
			UDim2.fromOffset(if i % 4 == 0 then 4 else 2, if i % 5 == 0 then 8 else 3),
			UDim2.fromScale(0.5, 0.5),
			primary:Lerp(secondary, rng:NextNumber()),
			0.2
		)
		spec.Rotation = math.deg(angle) + 90
		local target =
			UDim2.fromScale(0.5 + math.cos(angle) * radius, 0.5 + math.sin(angle) * radius)
		Fx.tween(
			spec,
			TweenInfo.new(rng:NextNumber(1, 2.7), Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Position = target,
				BackgroundTransparency = 1,
			}
		)
	end
end

function Screen.clearRareRoll()
	local previous = reveal
	if previous then
		reveal = nil
		previous:Destroy()
	end
end

function Screen.rareRoll(titleId: string)
	local title = Fx.title(titleId)
	local parent = playerGui()
	if not title or not parent then
		return
	end
	Screen.clearRareRoll()
	local gui = overlay(parent, "RareTitleReveal", 100)
	reveal = gui
	local reduced = Motion.isReduced()

	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	group.Parent = gui
	Fx.tween(group, rush, { GroupTransparency = 0 })

	local back = frame(group, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), night, 0.13)
	local backdrop = Fx.gradient(back, night, title.primary:Lerp(night, 0.77))
	backdrop.Rotation = 22
	if not reduced then
		rays(
			group,
			title.primary,
			title.secondary:Lerp(Fx.white, 0.3),
			if title.order >= 13 then 22 else 16
		)
		dust(group, title.primary, title.secondary)
		local corona =
			frame(group, UDim2.fromScale(1.05, 1.05), UDim2.fromScale(0.5, 0.48), Fx.white, 1)
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.AspectType = Enum.AspectType.FitWithinMaxSize
		aspect.Parent = corona
		local hue = title.secondary:Lerp(title.primary, 0.52):Lerp(Fx.white, 0.2)
		Sigil.image(corona, "glow", hue, 1.58, 0.76, 1)
		local portal = Sigil.image(
			corona,
			if title.order >= 11 then "galaxy" else "vortex",
			hue,
			1.12,
			0.64,
			2
		)
		portal.Rotation = -22
		Fx.tween(
			portal,
			TweenInfo.new(3.05, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
			{ Rotation = 69 }
		)
		local ripple = Sigil.image(corona, "shockwave", hue, 0.24, 0.49, 3)
		Fx.tween(ripple, TweenInfo.new(1.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(1.9, 1.9),
			ImageTransparency = 1,
		})
	end

	local lockup = frame(group, UDim2.fromScale(0.88, 0.3), UDim2.fromScale(0.5, 0.48), night, 1)
	local name = label(
		lockup,
		title.name,
		UDim2.fromScale(0.5, 0.43),
		UDim2.fromScale(1, 0.6),
		Enum.Font.GothamBlack,
		94
	)
	name.Name = "Title"
	local stroke = Instance.new("UIStroke")
	stroke.Color = title.primary:Lerp(night, 0.72)
	stroke.Thickness = 3
	stroke.Parent = name
	local gradient =
		Fx.gradient(name, title.primary:Lerp(Fx.white, 0.35), title.secondary:Lerp(Fx.white, 0.43))
	if title.order >= 14 then
		gradient.Color = Fx.rainbow
	end
	gradient.Rotation = -10
	if not reduced then
		gradient.Offset = Vector2.new(-0.57, 0)
		Fx.tween(
			gradient,
			TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 1, true),
			{ Offset = Vector2.new(0.52, 0) }
		)
	end

	local line =
		frame(lockup, UDim2.fromScale(0.67, 0.012), UDim2.fromScale(0.5, 0.73), Fx.white, 0.08)
	local glint = Fx.gradient(line, title.primary, title.secondary)
	glint.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	local odds = label(
		lockup,
		Fx.odds(title.chance),
		UDim2.fromScale(0.5, 0.87),
		UDim2.fromScale(0.84, 0.21),
		Enum.Font.GothamBold,
		28
	)
	odds.TextColor3 = title.primary:Lerp(Fx.white, 0.66)
	local scale = Instance.new("UIScale")
	scale.Scale = if reduced then 1 else 0.44
	scale.Parent = lockup
	if not reduced then
		Fx.tween(scale, titlePop, { Scale = 1 })
	end

	local skip = Instance.new("TextButton")
	skip.Name = "SkipRareTitle"
	skip.Size = UDim2.fromScale(1, 1)
	skip.BackgroundTransparency = 1
	skip.AutoButtonColor = false
	skip.Text = ""
	skip.Modal = true
	skip.Parent = gui
	local hint = label(
		skip,
		"Tap to skip",
		UDim2.fromScale(0.5, 0.83),
		UDim2.fromScale(0.45, 0.04),
		Enum.Font.GothamMedium,
		15
	)
	hint.TextColor3 = Color3.fromRGB(224, 218, 233)
	hint.TextTransparency = 0.22

	local closing = false
	local function close()
		if closing or not gui.Parent then
			return
		end
		closing = true
		skip.Visible = false
		local fade = Fx.tween(
			group,
			TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ GroupTransparency = 1 }
		)
		fade.Completed:Once(function()
			if reveal == gui then
				reveal = nil
			end
			gui:Destroy()
		end)
	end
	skip.Activated:Connect(close)
	task.delay(2.75, close)
end

return Screen
