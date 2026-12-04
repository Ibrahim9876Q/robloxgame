--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Cinematic = require(Shared.Effects.TitleCinematic)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Session = require(script.Parent.RollSession)
local Theme = require(script.Parent.Theme)

local TitleReveal = {}

function TitleReveal.mount(parent: PlayerGui, root: Frame, scope: Scope.Scope)
	local stage =
		Gui.frame(root, "UltraRareTitle", UDim2.fromScale(0.92, 0.64), UDim2.fromScale(0.5, 0.5))
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Visible = false
	Gui.aspect(stage, 2.25)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(830, 370)
	limit.Parent = stage

	local plate, paint = Gui.tintedSlab(
		stage,
		"CalmBackdrop",
		UDim2.fromScale(1, 1),
		UDim2.fromScale(0, 0),
		Theme.rare,
		false
	)
	local banner =
		Gui.text(stage, "", UDim2.fromScale(0.88, 0.13), UDim2.fromScale(0.06, 0.10), 26, true)
	local name =
		Gui.text(stage, "", UDim2.fromScale(0.96, 0.34), UDim2.fromScale(0.5, 0.46), 84, true)
	name.AnchorPoint = Vector2.new(0.5, 0.5)
	name.TextWrapped = false
	name.TextScaled = true
	local typeGradient = Gui.gradient(name, Theme.text, Theme.muted, 12)
	local nameScale = Gui.scale(name)
	local odds =
		Gui.text(stage, "", UDim2.fromScale(0.94, 0.15), UDim2.fromScale(0.03, 0.64), 33, true)
	local track =
		Gui.frame(stage, "Horizon", UDim2.fromScale(0.68, 0.009), UDim2.fromScale(0.5, 0.63))
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.BackgroundColor3 = Theme.line
	track.BackgroundTransparency = 0.42
	local line = Gui.frame(track, "Light", UDim2.fromScale(0, 1))
	local horizon = Gui.gradient(line, Theme.text, Theme.rare, 0)
	line.BackgroundColor3 = Theme.text
	line.BackgroundTransparency = 0
	horizon.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.72),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 0.72),
	})

	local nextButton = Instance.new("TextButton")
	nextButton.Name = "Continue"
	nextButton.Size = UDim2.fromScale(0.39, 0.16)
	nextButton.Position = UDim2.fromScale(0.5, 0.91)
	nextButton.AnchorPoint = Vector2.new(0.5, 0.5)
	nextButton.BackgroundColor3 = Theme.ink
	nextButton.BackgroundTransparency = 0.15
	nextButton.Text = ""
	nextButton.Parent = stage
	local touchSize = Instance.new("UISizeConstraint")
	touchSize.MinSize = Vector2.new(100, 44)
	touchSize.Parent = nextButton
	Gui.corner(nextButton, 3)
	local border = Gui.stroke(nextButton, Theme.line, 1)
	Gui.text(
		nextButton,
		"CONTINUE",
		UDim2.fromScale(0.94, 0.60),
		UDim2.fromScale(0.03, 0.20),
		17,
		true
	)

	local active: Session.Result? = nil
	local effect: Cinematic.Effect? = nil
	local motion: Tween? = nil
	local reduced = false
	local function clearMotion()
		if motion then
			motion:Cancel()
			motion:Destroy()
			motion = nil
		end
	end
	local function clearEffect()
		if effect then
			effect.destroy()
			effect = nil
		end
	end
	local function clear()
		active = nil
		clearMotion()
		clearEffect()
		stage.Visible = false
	end

	scope.add(nextButton.Activated:Connect(Session.continueReveal))
	scope.onDestroy(clear)
	scope.state(function(state)
		if active and state.data.settings.reducedEffects and not reduced then
			reduced = true
			clearMotion()
			clearEffect()
			plate.Visible = true
			nameScale.Scale = 1
			line.Size = UDim2.fromScale(1, 1)
		end
	end)

	scope.add(Session.cinematic:Connect(function(result, build)
		clear()
		active = result
		reduced = Theme.reduced()
		local def = Theme.titles[result.titleId]
		local primary, secondary = Theme.titleColors(def)
		paint(secondary)
		plate.Visible = reduced
		banner.Text = "ULTRA-RARE TITLE"
		banner.TextColor3 = secondary
		name.Text = "ROLLING..."
		nameScale.Scale = 1
		typeGradient.Color = ColorSequence.new(Theme.text, Theme.muted)
		odds.Text = ""
		nextButton.Visible = false
		border.Color = secondary
		horizon.Color = ColorSequence.new(secondary, primary)
		line.Size = UDim2.fromScale(if reduced then 1 else 0, 1)
		stage.Visible = true
		if not reduced then
			effect =
				Cinematic.start(parent, primary, secondary, build, Theme.titlePower(def.chance))
			motion = Theme.tween(
				line,
				TweenInfo.new(build, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Size = UDim2.fromScale(1, 1) }
			)
		end
	end))

	scope.add(Session.revealed:Connect(function(result)
		if active ~= result then
			return
		end
		local def = Theme.titles[result.titleId]
		local primary, secondary = Theme.titleColors(def)
		clearMotion()
		line.Size = UDim2.fromScale(1, 1)
		banner.Text = if result.isNew then "NEW ULTRA-RARE TITLE" else "ULTRA-RARE TITLE"
		name.Text = def.name
		typeGradient.Color = ColorSequence.new(primary:Lerp(Theme.text, 0.28), secondary)
		odds.Text = Theme.titleOdds(def.chance)
		nextButton.Visible = true
		if effect then
			effect.land()
			local power = Theme.titlePower(def.chance)
			nameScale.Scale = 0.76 - power * 0.12
			motion = Theme.tween(
				nameScale,
				TweenInfo.new(0.74 + power * 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
		end
	end))

	scope.add(Session.finished:Connect(function(result)
		if active == result then
			clear()
		end
	end))
end

return TitleReveal
