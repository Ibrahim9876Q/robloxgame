--!strict
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local AmbientController = require(script.Parent.Parent.Controllers.AmbientController)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local Gui = require(script.Parent.Components.Gui)
local MenuView = require(script.Parent.MenuView)
local Scope = require(script.Parent.Scope)
local ScreenShake = require(script.Parent.ScreenShake)
local Style = require(script.Parent.Kit.Style)

local Settings = {}
type Setting =
	"autoRoll"
	| "reducedEffects"
	| "hideOtherAuras"
	| "autoAscend"
	| "screenShake"
	| "music"
local function add(
	parent: Instance,
	key: Setting,
	caption: string,
	order: number
): (boolean, boolean) -> ()
	local row = Kit.panel(parent, {
		size = UDim2.fromScale(1, 0.12),
		position = UDim2.fromScale(0, 0),
		border = Kit.colors.settings,
	})
	row.LayoutOrder = order
	Kit.text(row, caption, {
		size = UDim2.fromScale(0.69, 0.74),
		position = UDim2.fromScale(0.036, 0.13),
		textSize = 23,
		align = Enum.TextXAlignment.Left,
	})
	local on = false
	local toggle = Controls.action(
		row,
		"OFF",
		UDim2.fromScale(0.225, 0.76),
		UDim2.fromScale(0.757, 0.12),
		Kit.colors.advanced,
		function()
			if key == "screenShake" then
				local enabled = ScreenShake.preferences()
				ScreenShake.setEnabled(not enabled)
			elseif key == "music" then
				AmbientController.setMusicEnabled(not AmbientController.isMusicEnabled())
			else
				Net.event("SetSetting"):FireServer(key, not on)
			end
		end
	)
	return function(value, enabled)
		on = value
		toggle.setEnabled(enabled)
		toggle.setColor(if value then Kit.colors.prime else Kit.colors.advanced)
		toggle.label.Text = if not enabled then "LOCKED" elseif value then "ON" else "OFF"
		if key == "autoAscend" then
			row.Visible = enabled
		end
	end
end

local function addIntensity(parent: Frame): (number) -> ()
	local accent = Kit.colors.settings
	local row = Kit.panel(parent, {
		size = UDim2.fromScale(1, 0.181),
		position = UDim2.fromScale(0, 0),
		border = accent,
	})
	row.Name = "ShakeIntensity"
	row.LayoutOrder = 6
	Kit.text(row, "Shake Intensity", {
		size = UDim2.fromScale(0.31, 0.81),
		position = UDim2.fromScale(0.036, 0.095),
		align = Enum.TextXAlignment.Left,
		textSize = 22,
	})
	local percent = Kit.text(row, "", {
		size = UDim2.fromScale(0.13, 0.80),
		position = UDim2.fromScale(0.85, 0.10),
		textSize = 21,
	})
	local track = Style.button(row, UDim2.fromScale(0.355, 0.78), UDim2.fromScale(0.42, 0.11))
	track.Name = "IntensitySlider"
	track.BackgroundTransparency = 1
	track.Selectable = false
	local bar = Gui.frame(track, "Track", UDim2.fromScale(1, 0.52), UDim2.fromScale(0, 0.24))
	Gui.panelFace(bar, accent)
	local fill = Gui.frame(bar, "Fill", UDim2.fromScale(1, 1))
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = Style.white
	Gui.gradient(fill, accent:Lerp(Style.white, 0.40), accent:Lerp(Style.black, 0.36))
	local thumb = Gui.frame(bar, "Thumb", UDim2.new(0, 12, 1.43, 0))
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.panelFace(thumb, Style.white, Style.white)

	local function nudge(delta: number)
		local _, value = ScreenShake.preferences()
		ScreenShake.previewIntensity(value + delta)
		ScreenShake.commitIntensity()
	end
	Controls.action(
		row,
		"-",
		UDim2.fromScale(0.062, 0.76),
		UDim2.fromScale(0.346, 0.12),
		accent,
		function()
			nudge(-10)
		end,
		20
	)
	Controls.action(
		row,
		"+",
		UDim2.fromScale(0.062, 0.76),
		UDim2.fromScale(0.785, 0.12),
		accent,
		function()
			nudge(10)
		end,
		20
	)

	local scope = Scope.new(row)
	local pointer: InputObject? = nil
	local function preview(x: number)
		local width = track.AbsoluteSize.X
		if width > 0 then
			ScreenShake.previewIntensity((x - track.AbsolutePosition.X) / width * 100)
		end
	end
	local function finish()
		if pointer then
			pointer = nil
			ScreenShake.commitIntensity()
		end
	end
	scope.add(track.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if
			not pointer
			and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1)
		then
			pointer = input
			preview(input.Position.X)
		end
	end))
	scope.add(UserInputService.InputChanged:Connect(function(input: InputObject)
		local active = pointer
		if
			active
			and (
				active == input
				or (
					active.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				)
			)
		then
			preview(input.Position.X)
		end
	end))
	scope.add(UserInputService.InputEnded:Connect(function(input: InputObject)
		local active = pointer
		if
			active
			and (
				active == input
				or (
					active.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseButton1
				)
			)
		then
			finish()
		end
	end))
	scope.add(UserInputService.WindowFocusReleased:Connect(finish))
	scope.onDestroy(finish)

	return function(value)
		local fraction = value / 100
		fill.Size = UDim2.fromScale(fraction, 1)
		thumb.Position = UDim2.fromScale(fraction, 0.5)
		percent.Text = string.format("%d%%", value)
	end
end

function Settings.new(parent: Frame): (Types.ClientState) -> ()
	local contents =
		Gui.frame(parent, "Settings", UDim2.fromScale(0.987, 0.98), UDim2.fromScale(0.0065, 0.01))
	local list = Gui.list(contents, 0)
	list.Padding = UDim.new(0.014, 0)
	local autoRoll = add(contents, "autoRoll", "Auto Roll", 1)
	local reduced = add(contents, "reducedEffects", "Reduced Effects", 2)
	local hide = add(contents, "hideOtherAuras", "Hide Other Auras", 3)
	local autoAscend = add(contents, "autoAscend", "Auto Ascend", 4)
	local shake = add(contents, "screenShake", "Screen Shake", 5)
	local intensity = addIntensity(contents)
	local music = add(contents, "music", "Music", 7)
	local function drawMusic(enabled: boolean)
		music(enabled, true)
	end
	local function drawShake(enabled: boolean, percent: number)
		shake(enabled, true)
		intensity(percent)
	end
	drawShake(ScreenShake.preferences())
	drawMusic(AmbientController.isMusicEnabled())
	local scope = Scope.new(contents)
	scope.add(ScreenShake.changed:Connect(drawShake))
	scope.add(AmbientController.musicChanged:Connect(drawMusic))
	return function(state)
		local flags = state.data.settings
		autoRoll(flags.autoRoll, state.data.zones.aura_shrine == true)
		reduced(flags.reducedEffects, true)
		hide(flags.hideOtherAuras, true)
		autoAscend(flags.autoAscend, state.stats.autoAscendUnlocked)
	end
end

local menu = MenuView.new("Settings", "settings", Kit.colors.settings, Settings.new)
Settings.open = menu.open
Settings.close = menu.close

return Settings
