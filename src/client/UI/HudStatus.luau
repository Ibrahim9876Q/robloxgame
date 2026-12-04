--!strict
-- Phase 9 HUD ref, measured at 1920×1080: gold track 23 px tall,
-- dark RGB (36,25,7) with RGB (156,112,35) rim. Fill stops gold
-- RGB (255,245,123), (255,204,44), (255,237,82); diagonal banding.
-- Progress text sits at y≈34 (21 px orange-gold, 2.5 px edge) and y≈60
-- (19 px white). Event pill ~210×34 px with a black 16 px radius.
-- Boosts align 7 px from the right around mid-screen, title 23 px with
-- 21 px line spacing, no panel. Lines use stat hues and black outlines.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage").Shared
local Shop = require(Shared.Config.Shop)
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Style = require(script.Parent.Kit.Style)
local ComboMeter = require(script.Parent.ComboMeter)
local Navigation = require(script.Parent.Navigation)

local HudStatus = {}
type Draw = (Types.ClientState) -> ()
local gold = Color3.fromRGB(255, 212, 50)
local surgeNames = { runeLuck = "RUNE LUCK", essenceMult = "ESSENCE" } :: { [string]: string }

function HudStatus.progress(root: Frame, fill: Frame, player: Player): Draw
	local area = Gui.frame(
		root,
		"AscensionProgress",
		UDim2.fromScale(468 / 1920, 136 / 1080),
		UDim2.fromScale(0.5, 30 / 1080)
	)
	area.AnchorPoint = Vector2.new(0.5, 0)
	Gui.aspect(area, 468 / 136)
	local heading = Kit.text(area, "", {
		size = UDim2.fromScale(1, 28 / 136),
		position = UDim2.fromScale(0, 0),
		colors = { Color3.fromRGB(255, 222, 111), Color3.fromRGB(255, 155, 36) },
		stroke = 2.5,
		textSize = 23,
	})
	local sub = Kit.text(area, "", {
		size = UDim2.fromScale(1, 27 / 136),
		position = UDim2.fromScale(0, 28 / 136),
		stroke = 2.1,
		textSize = 21,
	})
	local combo = Gui.frame(area, "ComboDisplay", UDim2.fromScale(1, 1))
	ComboMeter.new(combo, player)
	local scope = Scope.new(area)
	local menuOpen = false
	local function fit()
		local view = root.AbsoluteSize
		local compact = view.Y > 0 and view.Y < 600 and view.X > view.Y
		area.Size = if compact
			then UDim2.fromScale(0.39, 0.19)
			else UDim2.fromScale(468 / 1920, 136 / 1080)
		area.Position = UDim2.fromScale(0.5, if compact then 0.044 else 30 / 1080)
		combo.Visible = not compact or not menuOpen
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	scope.add(Navigation.changed:Connect(function(page)
		menuOpen = page ~= nil
		fit()
	end))
	fit()
	local motion: Tween? = nil
	local lastFraction = -1
	scope.onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)
	return function(state)
		local progress = state.data.essenceThisAscension
		local requirement = state.stats.ascendRequirement
		local fraction = Theme.fraction(progress, requirement)
		heading.Text = string.format(
			"Progress to Ascension %d: %.2f%%",
			state.data.ascensions + 1,
			fraction * 100
		)
		sub.Text = BigNum.format(progress) .. "/" .. BigNum.format(requirement) .. " Essence"
		if fraction ~= lastFraction or state.data.settings.reducedEffects then
			if motion then
				motion:Cancel()
				motion = nil
			end
			local size = UDim2.fromScale(fraction, 1)
			if lastFraction < 0 or state.data.settings.reducedEffects then
				fill.Size = size
			else
				motion = Theme.tween(fill, Theme.soft, { Size = size })
			end
			lastFraction = fraction
		end
	end
end

function HudStatus.strip(playerGui: PlayerGui, lifetime: Scope.Scope): (Frame, ScreenGui)
	local screen, root = Gui.screen(playerGui, "EssenceProgressStrip", 9)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
	local track = Gui.frame(root, "GoldProgress", UDim2.fromScale(1, 23 / 1080))
	track.BackgroundColor3 = Color3.fromRGB(36, 25, 7)
	Gui.stroke(track, Color3.fromRGB(156, 112, 35), 1.5, 0.15)
	track.ClipsDescendants = true
	local fill = Gui.frame(track, "Fill", UDim2.fromScale(0, 1))
	Style.ribbon(fill, gold, 90)
	lifetime.onDestroy(function()
		screen:Destroy()
	end)
	return fill, screen
end

function HudStatus.eventPill(playerGui: PlayerGui, player: Player, lifetime: Scope.Scope): ScreenGui
	local screen, root = Gui.screen(playerGui, "EssenceLiveEvent", 11)
	screen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	local pill =
		Gui.frame(root, "EventPill", UDim2.fromScale(0.7, 0.9), UDim2.fromScale(0.008, 0.5))
	pill.AnchorPoint = Vector2.new(0, 0.5)
	pill.BackgroundColor3 = Color3.fromRGB(18, 17, 18)
	pill.BackgroundTransparency = 0.13
	local aspect = Gui.aspect(pill, 6.5)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	local label = Kit.text(pill, "", {
		size = UDim2.fromScale(0.91, 0.83),
		position = UDim2.fromScale(0.045, 0.085),
		textSize = 13,
		stroke = 0,
	})
	label.FontFace = Kit.font("Bold")

	local hideAtEnd: thread? = nil
	local function refresh()
		if hideAtEnd then
			task.cancel(hideAtEnd)
			hideAtEnd = nil
		end
		local text = player:GetAttribute("EventBannerText")
		local endsAt = player:GetAttribute("EventEndsAt")
		local remaining = if typeof(endsAt) == "number"
			then endsAt - Workspace:GetServerTimeNow()
			else nil
		if typeof(text) ~= "string" or text == "" or remaining == nil or not (remaining > 0) then
			pill.Visible = false
			return
		end
		label.Text = text
		aspect.AspectRatio = math.clamp(#text / 5.9, 3.5, 11)
		pill.Visible = true
		hideAtEnd = task.delay(remaining, function()
			hideAtEnd = nil
			pill.Visible = false
		end)
	end
	lifetime.add(player:GetAttributeChangedSignal("EventBannerText"):Connect(refresh))
	lifetime.add(player:GetAttributeChangedSignal("EventEndsAt"):Connect(refresh))
	lifetime.onDestroy(function()
		if hideAtEnd then
			task.cancel(hideAtEnd)
		end
		screen:Destroy()
	end)
	refresh()
	return screen
end

function HudStatus.boosts(root: Frame, player: Player, scope: Scope.Scope)
	local scale = 248 / 1920
	local list = Gui.frame(
		root,
		"ComboBoosts",
		UDim2.fromScale(scale, 110 / 1080),
		UDim2.fromScale(0.996, 0.435)
	)
	list.AnchorPoint = Vector2.new(1, 0)
	Gui.aspect(list, 248 / 110)
	local arrangement = Gui.list(list, 0)
	arrangement.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local function line(value: string, color: Color3, height: number, size: number): TextLabel
		return Kit.text(list, value, {
			size = UDim2.fromScale(1, height / 110),
			position = UDim2.fromScale(0, 0),
			colors = { color:Lerp(Style.white, 0.45), color },
			textSize = size,
			align = Enum.TextXAlignment.Right,
			stroke = 1.8,
		})
	end
	local title = line("COMBO BOOSTS", Style.white, 27, 24)
	title.LayoutOrder = 1
	local time = line("", Color3.fromRGB(207, 235, 196), 24, 21)
	time.LayoutOrder = 2
	local labels: { TextLabel } = {}
	for index, surge in Shop.Surges do
		local key = if surge.stat == "essenceMult" then "essence" else surge.stat
		local label = line("", Kit.colors[key] or Style.white, 22, 20)
		label.LayoutOrder = index + 2
		labels[index] = label
	end

	local function refresh()
		local now = Workspace:GetServerTimeNow()
		local remaining = 0
		for index, surge in Shop.Surges do
			local endTime = player:GetAttribute(surge.untilAttribute)
			local multiplier = player:GetAttribute(surge.multiplierAttribute)
			local seconds = if typeof(endTime) == "number" then math.ceil(endTime - now) else 0
			local label = labels[index]
			label.Visible = seconds > 0 and typeof(multiplier) == "number" and multiplier > 1
			if label.Visible and typeof(multiplier) == "number" then
				remaining = math.max(remaining, seconds)
				label.Text = "x"
					.. BigNum.format(multiplier)
					.. " "
					.. (surgeNames[surge.stat] or string.upper(surge.stat))
			end
		end
		list.Visible = remaining > 0
		if list.Visible then
			time.Text =
				string.format("%dm %02ds TIME LEFT", math.floor(remaining / 60), remaining % 60)
		end
	end
	for _, surge in Shop.Surges do
		scope.add(player:GetAttributeChangedSignal(surge.untilAttribute):Connect(refresh))
		scope.add(player:GetAttributeChangedSignal(surge.multiplierAttribute):Connect(refresh))
	end
	local timer = task.spawn(function()
		while true do
			task.wait(1)
			refresh()
		end
	end)
	scope.onDestroy(function()
		task.cancel(timer)
	end)
	refresh()
end

return HudStatus
