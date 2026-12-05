--!strict
-- Ref 20 / capture-11 at 1920x1080, estimated from the visible perspective:
-- pink heading ~336x44 px; each visible card ~185–260x218–245 px, gaps
-- ~12–20 px. Name/task/level use ~16/13/12 px glyphs. Square-ish rim
-- ~1–2 px with ~3 px corners. Icon ~102x105 px; reward line ~14 px.
-- Dark fill (12,10,14) at ~30% transparency, tinted near the top; header
-- stops 0/.5/1: (255,158,217)/(244,66,170)/(196,23,133). Black text
-- stroke ~2 px. Lime bar ~176x11 px with 5 px ends and a dark olive
-- track, stops (223,255,131)/(148,242,49)/(72,162,25). Reward-to-bar gap ~4 px.
local Shared = game:GetService("ReplicatedStorage").Shared
local Achievements = require(Shared.Config.Achievements)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Style = require(script.Parent.Kit.Style)
local Glyphs = require(script.Parent.Kit.Glyphs)
local StatNames = require(script.Parent.StatNames)
local Theme = require(script.Parent.Theme)
local WorldPanels = require(script.Parent.WorldPanels)

local AchievementsBoard = {}
local aspect = 3.45
local colors = Kit.colors
local rgb = Color3.fromRGB
local white = Color3.new(1, 1, 1)
local fillTween = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local tints: { [Achievements.AchievementId]: Color3 } = {
	essenceCollected = rgb(115, 216, 255),
	runesOpened = rgb(174, 62, 255),
	ascensions = rgb(126, 238, 86),
	rebirths = Config.Rebirth.accent,
	titlesRolled = rgb(243, 118, 171),
	starsCollected = rgb(255, 189, 58),
	firstUltraRareTitle = rgb(150, 163, 255),
}

local fallback: BasePart? = nil
local fallbackSpawn: BasePart? = nil

function AchievementsBoard.clearFallback()
	if fallback then
		fallback:Destroy()
		fallback = nil
	end
	fallbackSpawn = nil
end

function AchievementsBoard.anchor(boards: Instance?, anchor: BasePart?): BasePart?
	if anchor and anchor ~= fallback then
		AchievementsBoard.clearFallback()
		return anchor
	end
	local world = if boards then boards.Parent else nil
	local spawn = if world then world:FindFirstChild("Spawn") else nil
	if not spawn or not spawn:IsA("BasePart") or not boards then
		AchievementsBoard.clearFallback()
		return nil
	end
	if fallback and fallback.Parent == boards and fallbackSpawn == spawn then
		return fallback
	end
	AchievementsBoard.clearFallback()

	local center = spawn.CFrame:PointToWorldSpace(Vector3.new(34, 6.2, -9))
	local approach = spawn.CFrame:PointToWorldSpace(Vector3.new(4, 6.2, 3))
	local part = Instance.new("Part")
	part.Name = "Achievements"
	part.Size = Vector3.new(11.5 * aspect, 11.5, 0.1)
	part.CFrame = CFrame.lookAt(center, approach)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = boards
	fallback = part
	fallbackSpawn = spawn
	return part
end

local function line(
	parent: Instance,
	text: string,
	y: number,
	height: number,
	top: number,
	tint: { Color3 }?
): TextLabel
	return Kit.text(parent, text, {
		size = UDim2.fromScale(0.94, height),
		position = UDim2.fromScale(0.03, y),
		textSize = top,
		stroke = 2.5,
		colors = tint,
	})
end

local function drawIcon(card: Frame, name: string, tint: Color3)
	local slot = Gui.frame(card, "Icon", UDim2.fromScale(0.65, 0.45), UDim2.fromScale(0.5, 0.55))
	slot.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.square(slot)
	local icon = Kit.icon(name)
	if typeof(icon) == "string" then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = icon
		image.ImageColor3 = tint
		image.Parent = slot
	else
		local artwork = icon(slot)
		for _, piece in artwork:GetDescendants() do
			if piece:IsA("TextLabel") then
				piece.TextColor3 = white
				Gui.gradient(piece, tint:Lerp(white, 0.68), tint, 90)
			elseif
				piece:IsA("GuiObject")
				and piece.BackgroundTransparency == 0
				and piece.BackgroundColor3 == white
			then
				Gui.gradient(piece, tint:Lerp(white, 0.58), tint, 90)
			end
		end
	end
end

local function card(
	root: Frame,
	def: Achievements.Definition,
	index: number
): (Types.ClientState) -> ()
	local tint = tints[def.id]
	local maxLevel = Achievements.maxLevel(def)
	local gap = 0.014
	local width = (0.98 - (#Achievements.Definitions - 1) * gap) / #Achievements.Definitions
	local panel = Kit.panel(root, {
		size = UDim2.fromScale(width, 0.773),
		position = UDim2.fromScale(0.01 + (width + gap) * (index - 1), 0.217),
		border = tint:Lerp(rgb(235, 209, 133), 0.44),
		fill = rgb(12, 10, 14),
	})
	panel.Name = def.id
	Gui.gradient(panel, tint:Lerp(rgb(12, 10, 14), 0.62), rgb(12, 10, 14), 90)
	local nameColors = if def.id == "essenceCollected"
		then { white, rgb(187, 226, 240) }
		else { tint:Lerp(white, 0.55), tint }
	line(panel, string.upper(def.name), 0.045, 0.105, 38, nameColors)
	local taskLine = line(panel, "", 0.145, 0.076, 32)
	taskLine.Name = "Task"
	local levelLine = line(panel, "", 0.216, 0.075, 31)
	levelLine.Name = "Level"
	drawIcon(panel, def.icon, tint)

	local reward = line(panel, "", 0.77, 0.086, 34, { white, colors.success:Lerp(white, 0.6) })
	reward.Name = "Reward"
	local track =
		Gui.frame(panel, "Progress", UDim2.fromScale(0.90, 0.081), UDim2.fromScale(0.05, 0.875))
	Gui.panelFace(track, rgb(89, 145, 28), rgb(26, 39, 14))
	track.ClipsDescendants = true
	local fill = Gui.frame(track, "Fill", UDim2.fromScale(0, 1))
	fill.BackgroundColor3 = white
	fill.BackgroundTransparency = 0
	Gui.corner(fill, 2)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(223, 255, 131)),
		ColorSequenceKeypoint.new(0.5, rgb(148, 242, 49)),
		ColorSequenceKeypoint.new(1, rgb(72, 162, 25)),
	})
	gradient.Rotation = 90
	gradient.Parent = fill
	local amount = line(track, "", 0, 1, 24)
	amount.Name = "Collected"
	amount.ZIndex = fill.ZIndex + 1
	local countUp = Counter.bind(amount, BigNum.zero())

	local lastLevel = -1
	local threshold = BigNum.one()
	local lastProgress: Types.BigNum? = nil
	local lastReduced = false
	local motion: Tween? = nil
	panel.Destroying:Once(function()
		if motion then
			motion:Cancel()
		end
	end)
	return function(state: Types.ClientState)
		local data = state.data
		local level = math.clamp(data.achievements[def.id] or 0, 0, maxLevel)
		local progress = Formulas.achievementProgress(data, def.id)
		local maxed = level >= maxLevel
		local reduced = data.settings.reducedEffects
		local oldProgress = lastProgress
		if
			level == lastLevel
			and reduced == lastReduced
			and oldProgress
			and BigNum.eq(oldProgress, progress)
		then
			return
		end
		if level ~= lastLevel then
			threshold = Formulas.achievementThreshold(def, level + 1)
			taskLine.Text = if maxed
				then (if maxLevel == 1 then "Complete" else "All levels complete")
				else string.format(def.goal, BigNum.format(threshold))
			levelLine.Text = if maxLevel == 1
				then (if maxed then "UNLOCKED" else "LOCKED")
				else string.format("LEVEL %d/%d", level, maxLevel)
			reward.Text = "x"
				.. BigNum.format(1 + level * def.bonusPerLevel)
				.. " "
				.. StatNames[def.stat]
		end
		local fraction = if maxed then 1 else Theme.fraction(progress, threshold)
		local target = UDim2.fromScale(fraction, 1)
		if motion then
			motion:Cancel()
			motion = nil
		end
		if oldProgress and not reduced then
			motion = Theme.tween(fill, fillTween, { Size = target })
		else
			fill.Size = target
		end
		countUp(BigNum.min(progress, threshold), not oldProgress or reduced)
		lastLevel = level
		lastProgress = progress
		lastReduced = reduced
	end
end

function AchievementsBoard.new(anchor: BasePart): WorldPanels.View
	local surface = WorldPanels.surface("Achievements", anchor)
	surface.Brightness = 1
	surface.PixelsPerStud = 35
	local accent = rgb(244, 66, 170)
	local root = Kit.panel(surface, {
		size = UDim2.fromScale(0.99, 0.98),
		position = UDim2.fromScale(0.5, 0.5),
		border = accent,
	})
	root.Name = "Achievements"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.aspect(root, aspect)
	local header =
		Gui.frame(root, "Ribbon", UDim2.fromScale(0.98, 0.181), UDim2.fromScale(0.01, 0.018))
	Style.ribbon(header, accent)
	Gui.stroke(header, Style.black, 4).BorderStrokePosition = Enum.BorderStrokePosition.Inner
	Glyphs.draw(header, "sparkle", UDim2.fromScale(0.06, 0.62), UDim2.fromScale(0.922, 0.19))
	line(header, "ACHIEVEMENTS", 0.06, 0.88, 81)
	local cards: { (Types.ClientState) -> () } = {}
	for index, def in Achievements.Definitions do
		cards[index] = card(root, def, index)
	end
	return {
		gui = surface,
		draw = function(state)
			for _, draw in cards do
				draw(state)
			end
		end,
	}
end

return AchievementsBoard
