--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local BigNum = require(Shared.Util.BigNum)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)

local BASE_WIDTH = 208
local ComboMeter = {
	HEIGHT = 62,
	MAX_WIDTH = 286,
}
local DEFAULT_RANK = Config.COMBO_RANKS[1].rank
local DRAIN = TweenInfo.new(Config.COMBO_TIMEOUT, Enum.EasingStyle.Linear)
local palette = {
	F = Color3.fromRGB(175, 198, 239),
	D = Color3.fromRGB(135, 235, 95),
	C = Color3.fromRGB(66, 245, 197),
	B = Color3.fromRGB(70, 158, 255),
	A = Color3.fromRGB(192, 111, 255),
	S = Color3.fromRGB(255, 205, 69),
	SS = Color3.fromRGB(255, 100, 182),
	SSS = Color3.fromRGB(111, 254, 255),
} :: { [string]: Color3 }

function ComboMeter.scale(progressScale: number): number
	return math.clamp(progressScale, 0.84, 1.05)
end

local function fixedLabel(
	parent: Frame,
	text: string,
	size: UDim2,
	position: UDim2,
	pixels: number
): TextLabel
	local label = Gui.text(parent, text, size, position, pixels, true)
	label.TextScaled = false
	label.TextWrapped = false
	label.TextSize = pixels
	return label
end

function ComboMeter.new(parent: Frame, player: Player): Frame
	local root = Gui.frame(parent, "EssenceCombo", UDim2.fromOffset(BASE_WIDTH, ComboMeter.HEIGHT))
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Visible = false
	local panel, _, wash, border = Gui.slab(
		root,
		"Combo",
		UDim2.fromScale(1, 1),
		UDim2.fromScale(0.5, 0.5),
		palette[DEFAULT_RANK]
	)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	local zoom = Gui.scale(panel)

	local caption =
		Gui.left(fixedLabel(panel, "COMBO", UDim2.fromOffset(106, 15), UDim2.fromOffset(12, 4), 12))
	caption.Name = "Caption"
	local score =
		Gui.left(fixedLabel(panel, "", UDim2.new(1, -113, 0, 38), UDim2.fromOffset(12, 16), 34))
	score.Name = "Count"
	score.TextTruncate = Enum.TextTruncate.AtEnd

	local rank =
		fixedLabel(panel, DEFAULT_RANK, UDim2.fromOffset(93, 45), UDim2.new(1, -8, 0, 5), 40)
	rank.Name = "Rank"
	rank.AnchorPoint = Vector2.new(1, 0)
	rank.TextStrokeTransparency = 1
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	outline.Color = Theme.ink
	outline.Thickness = 2.5
	outline.Parent = rank

	local track = Gui.frame(panel, "Timer", UDim2.new(1, -24, 0, 4), UDim2.fromOffset(12, 55))
	track.BackgroundColor3 = Theme.ink
	Gui.corner(track, 2)
	local fill = Gui.frame(track, "Remaining", UDim2.fromScale(1, 1))
	fill.BackgroundColor3 = Theme.text
	Gui.corner(fill, 2)
	local streak = Gui.gradient(fill, palette[DEFAULT_RANK], Theme.text, 0)
	local drain: Tween? = nil
	local pop: Tween? = nil
	local expired: RBXScriptConnection? = nil
	local lastCount = 0
	local lastRank: string? = nil
	local refreshQueued = false

	local function stopDrain()
		if expired then
			expired:Disconnect()
		end
		expired = nil
		if drain then
			drain:Cancel()
		end
		drain = nil
	end

	local function refresh()
		refreshQueued = false
		if not root.Parent then
			return
		end
		local count = player:GetAttribute("Combo")
		local grade = player:GetAttribute("ComboRank")
		local value = if typeof(count) == "number" then count else 0
		if value < 2 then
			lastCount = value
			root.Visible = false
			stopDrain()
			if pop then
				pop:Cancel()
			end
			zoom.Scale = 1
			return
		end

		local currentRank = if typeof(grade) == "string" and palette[grade]
			then grade
			else DEFAULT_RANK
		if lastRank ~= currentRank then
			lastRank = currentRank
			local accent = palette[currentRank]
			rank.Text = currentRank
			rank.TextColor3 = accent
			caption.TextColor3 = Theme.readable(accent)
			border.Color = accent
			border.Transparency = 0.27
			wash.Color = ColorSequence.new(accent:Lerp(Theme.ink, 0.76), Theme.ink)
			streak.Color = ColorSequence.new(accent, Theme.readable(accent))
		end
		if lastCount == value then
			return
		end

		local increased = value > lastCount
		lastCount = value
		local display = "x" .. BigNum.format(value)
		score.Text = display
		-- Give long counts more space while leaving the rank a fixed slot.
		local width = math.clamp(BASE_WIDTH + (#display - 4) * 20, BASE_WIDTH, ComboMeter.MAX_WIDTH)
		root.Size = UDim2.fromOffset(width, ComboMeter.HEIGHT)
		root.Visible = true
		stopDrain()
		fill.Size = UDim2.fromScale(1, 1)
		local countdown = Theme.tween(fill, DRAIN, { Size = UDim2.fromScale(0, 1) })
		drain = countdown
		expired = countdown.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and drain == countdown then
				root.Visible = false
			end
		end)

		local state = StateController.get()
		if pop then
			pop:Cancel()
		end
		if increased and not (state and state.data.settings.reducedEffects) then
			zoom.Scale = 1.115
			pop = Theme.tween(zoom, Theme.pop, { Scale = 1 })
		else
			zoom.Scale = 1
		end
	end

	local function queue()
		if refreshQueued then
			return
		end
		refreshQueued = true
		task.defer(refresh)
	end

	local scope = Scope.new(root)
	scope.add(player:GetAttributeChangedSignal("Combo"):Connect(queue))
	scope.add(player:GetAttributeChangedSignal("ComboRank"):Connect(queue))
	scope.onDestroy(function()
		stopDrain()
		if pop then
			pop:Cancel()
		end
	end)
	refresh()
	return root
end

return ComboMeter
