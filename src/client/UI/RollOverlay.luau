--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Screen = require(Shared.Effects.Screen)
local StateController = require(script.Parent.Parent.Controllers.StateController)

local Session = require(script.Parent.RollSession)
local ComboMeter = require(script.Parent.ComboMeter)
local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local Icons = require(script.Parent.Icons)
local Gui = require(script.Parent.Components.Gui)

local RollOverlay = {}
local RARE_ROLL = 1000
local TICK = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local LAND = TweenInfo.new(0.31, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local LIGHT = TweenInfo.new(0.40, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function RollOverlay.mount(root: Frame, scope: Scope.Scope)
	local shade = Gui.frame(root, "RollShade", UDim2.fromScale(1, 1))
	shade.BackgroundColor3 = Theme.ink
	shade.Visible = false

	local stage = Gui.frame(root, "TitleReel", UDim2.fromScale(1, 1))
	stage.Visible = false
	local stageScale = Gui.scale(stage)
	local limit = Instance.new("UISizeConstraint")
	limit.Parent = stage

	local panel, tint = Gui.tintedSlab(
		stage,
		"Roll",
		UDim2.fromScale(0.965, 0.88),
		UDim2.fromScale(0.0175, 0.055),
		Theme.rare,
		false
	)
	local crown = Icons.new(
		panel,
		"titles",
		UDim2.fromScale(0.16, 0.22),
		UDim2.fromScale(0.42, 0.04),
		Theme.rare
	)
	crown.root.AnchorPoint = Vector2.new(0.5, 0)
	crown.root.Position = UDim2.fromScale(0.5, 0.04)
	local title =
		Gui.text(panel, "", UDim2.fromScale(0.92, 0.48), UDim2.fromScale(0.5, 0.50), 68, true)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.TextWrapped = false
	title.TextScaled = true -- setting TextWrapped = false resets TextScaled in current Roblox
	local textCap = title:FindFirstChildOfClass("UITextSizeConstraint")
	local titleGlow = Gui.gradient(title, Theme.text, Theme.rare, 18)
	local zoom = Gui.scale(title)
	local odds =
		Gui.text(panel, "", UDim2.fromScale(0.89, 0.20), UDim2.fromScale(0.055, 0.745), 26, true)
	odds.TextWrapped = false
	odds.TextScaled = true -- see title above
	local ray =
		Gui.frame(panel, "Accent", UDim2.fromScale(0.67, 0.016), UDim2.fromScale(0.165, 0.741))
	ray.BackgroundColor3 = Theme.text
	ray.BackgroundTransparency = 0
	Gui.corner(ray, 2)
	local glint = Gui.gradient(ray, Theme.rare, Theme.text, 0)
	local bloom = Gui.stroke(panel, Theme.text, 2, 1)
	local motion: Tween? = nil
	local halo: Tween? = nil
	local fadePanel: Tween? = nil
	local fadeShade: Tween? = nil
	local closing: RBXScriptConnection? = nil
	local visible = false
	local automatic = false
	local reduced = false

	local function readReduced(): boolean
		local state = StateController.get()
		return state ~= nil and state.data.settings.reducedEffects
	end

	local function layout()
		local size = root.AbsoluteSize
		if automatic then
			local hudScale = math.min(size.X / 610, size.Y / 580, size.X / 575, 1.22)
			stage.AnchorPoint = Vector2.new(0.5, 0)
			local top =
				math.round(28 + 100 * hudScale + ComboMeter.HEIGHT * ComboMeter.scale(hudScale))
			stage.Position = UDim2.new(0.5, 0, 0, top)
			stage.Size = UDim2.fromScale(0.76, 0.21)
			limit.MaxSize = Vector2.new(460, 111)
		else
			stage.AnchorPoint = Vector2.new(0.5, 0.5)
			stage.Position = UDim2.fromScale(0.5, 0.48)
			stage.Size = UDim2.fromScale(0.89, 0.36)
			limit.MaxSize = Vector2.new(720, 254)
		end
		if textCap then
			textCap.MaxTextSize = if automatic then 37 else 68
		end
	end

	local function cancelFade()
		if closing then
			closing:Disconnect()
		end
		closing = nil
		if fadePanel then
			fadePanel:Cancel()
		end
		if fadeShade then
			fadeShade:Cancel()
		end
	end

	local function open(auto: boolean)
		cancelFade()
		reduced = readReduced()
		visible = true
		automatic = auto
		stage.Visible = true
		stageScale.Scale = 1
		shade.Visible = not auto and not reduced
		shade.BackgroundTransparency = 1
		if shade.Visible then
			fadeShade = Theme.tween(shade, FADE, { BackgroundTransparency = 0.37 })
		end
		layout()
	end

	local function close(immediate: boolean)
		cancelFade()
		visible = false
		if immediate then
			stage.Visible = false
			shade.Visible = false
			return
		end

		fadeShade = Theme.tween(shade, FADE, { BackgroundTransparency = 1 })
		local leaving = Theme.tween(stageScale, FADE, { Scale = 0.94 })
		fadePanel = leaving
		closing = leaving.Completed:Once(function()
			closing = nil
			if not visible then
				stage.Visible = false
				shade.Visible = false
			end
		end)
	end

	local function color(primary: Color3, secondary: Color3)
		tint(primary)
		local bright = Theme.readable(primary)
		local edge = Theme.readable(secondary)
		crown.setColor(bright)
		titleGlow.Color = ColorSequence.new(bright:Lerp(Theme.text, 0.27), edge)
		bloom.Color = bright
		glint.Color = ColorSequence.new(bright, edge)
		odds.TextColor3 = Theme.text
	end

	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	scope.add(Session.ticked:Connect(function(auto, candidate)
		if not root.Parent then
			return
		end
		if not visible then
			open(auto)
		end
		odds.Text = ""
		ray.Visible = false
		title.Text = if candidate then candidate.name else "ROLLING..."
		if candidate then
			color(candidate.primary, candidate.secondary)
			if not reduced then
				if motion then
					motion:Cancel()
				end
				zoom.Scale = 0.88
				motion = Theme.tween(zoom, TICK, { Scale = 1 })
			end
		else
			color(Theme.rare, Theme.text)
			zoom.Scale = 1
		end
	end))
	scope.add(Session.revealed:Connect(function(result)
		if not result.isNew or not root.Parent then
			return
		end
		local def = Theme.titles[result.titleId]
		if not def or def.chance >= Theme.titleCinematicOdds then
			return
		end
		if not visible then
			open(result.auto)
		end
		color(def.primary, def.secondary)
		title.Text = def.name
		odds.Text = (if result.isNew then "NEW   •   " else "") .. Theme.titleOdds(def.chance)
		ray.Visible = true
		if not reduced then
			if motion then
				motion:Cancel()
			end
			if halo then
				halo:Cancel()
			end
			zoom.Scale = 0.83
			bloom.Thickness = 7
			bloom.Transparency = 0.04
			motion = Theme.tween(zoom, LAND, { Scale = 1 })
			halo = Theme.tween(bloom, LIGHT, { Transparency = 1, Thickness = 15 })
		end
	end))
	scope.add(Session.finished:Connect(function(result)
		if not result.isNew or not root.Parent then
			return
		end
		local def = Theme.titles[result.titleId]
		if def and def.chance >= Theme.titleCinematicOdds then
			return
		end
		local rare = def ~= nil and def.chance >= RARE_ROLL
		close(rare or reduced)
		if rare then
			Screen.rareRoll(result.titleId)
		end
	end))
	scope.add(Session.cinematic:Connect(function(result)
		if result.isNew then
			close(true)
			Screen.clearRareRoll()
		end
	end))
	scope.onDestroy(function()
		cancelFade()
		if motion then
			motion:Cancel()
		end
		if halo then
			halo:Cancel()
		end
	end)
end

return RollOverlay
