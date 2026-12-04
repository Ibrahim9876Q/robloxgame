--!strict
-- Ref 02 + phase 9 HUD at 1080p: combo caption 20 px, rank 30 px,
-- centered under progress. Bar 141×7 px, 4 px radius, dark RGB (14,13,16)
-- track, 2 px outline. Fill RGB (54,255,132) through (249,245,113) to
-- (255,144,71) at 0/.5/1. Rank gold (255,236,114) to (255,153,36).
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local BigNum = require(Shared.Util.BigNum)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Style = require(script.Parent.Kit.Style)

local ComboMeter = { HEIGHT = 76 }
local DRAIN = TweenInfo.new(Config.COMBO_TIMEOUT, Enum.EasingStyle.Linear)

-- RollOverlay uses this to reserve space for the HUD's combo.
function ComboMeter.scale(progressScale: number): number
	return math.min(progressScale, 1)
end

function ComboMeter.new(parent: Frame, player: Player): Frame
	local root = Gui.frame(
		parent,
		"EssenceCombo",
		UDim2.fromScale(1, 76 / 136),
		UDim2.fromScale(0, 60 / 136)
	)
	root.Visible = false
	local score = Kit.text(root, "", {
		size = UDim2.fromScale(1, 0.36),
		position = UDim2.fromScale(0, 0),
		textSize = 23,
		stroke = 2.75,
	})
	local rank = Kit.text(root, "", {
		size = UDim2.fromScale(1, 0.52),
		position = UDim2.fromScale(0, 0.35),
		textSize = 34,
		stroke = 3,
		colors = { Color3.fromRGB(255, 241, 131), Color3.fromRGB(255, 154, 36) },
	})
	local track =
		Gui.frame(root, "Timer", UDim2.fromScale(152 / 468, 9 / 76), UDim2.fromScale(0.5, 0.91))
	track.AnchorPoint = Vector2.new(0.5, 0)
	Gui.panelFace(track, Color3.fromRGB(117, 78, 41), Style.fill)
	track.ClipsDescendants = true
	local fill = Gui.frame(track, "Remaining", UDim2.fromScale(1, 1))
	fill.BackgroundColor3 = Style.white
	fill.BackgroundTransparency = 0
	Gui.corner(fill, 2)
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = Style.gradient({
		Color3.fromRGB(54, 255, 132),
		Color3.fromRGB(249, 245, 113),
		Color3.fromRGB(255, 144, 71),
	})
	rainbow.Parent = fill

	local drain: Tween? = nil
	local expire: RBXScriptConnection? = nil
	local lastCount = 0
	local queued = false
	local alive = true
	local function stop()
		if expire then
			expire:Disconnect()
			expire = nil
		end
		if drain then
			drain:Cancel()
			drain = nil
		end
	end
	local function refresh()
		queued = false
		if not alive then
			return
		end
		local count = player:GetAttribute("Combo")
		local grade = player:GetAttribute("ComboRank")
		local value = if typeof(count) == "number" then count else 0
		if value < 2 then
			lastCount = value
			root.Visible = false
			stop()
			return
		end
		rank.Text = if typeof(grade) == "string" then grade else Config.COMBO_RANKS[1].rank
		if value == lastCount then
			return
		end
		lastCount = value
		score.Text = "COMBO: x" .. BigNum.format(value)
		root.Visible = true
		stop()
		fill.Size = UDim2.fromScale(1, 1)
		local countdown = Theme.tween(fill, DRAIN, { Size = UDim2.fromScale(0, 1) })
		drain = countdown
		expire = countdown.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and drain == countdown then
				root.Visible = false
			end
		end)
	end
	local function queue()
		if not queued then
			queued = true
			task.defer(refresh)
		end
	end
	local scope = Scope.new(root)
	scope.add(player:GetAttributeChangedSignal("Combo"):Connect(queue))
	scope.add(player:GetAttributeChangedSignal("ComboRank"):Connect(queue))
	scope.onDestroy(function()
		alive = false
		stop()
	end)
	refresh()
	return root
end

return ComboMeter
