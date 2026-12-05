--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local StateController = require(script.Parent.Parent.Controllers.StateController)
local Button = require(script.Parent.Components.Button)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Navigation = require(script.Parent.Navigation)
local ProgressBar = require(script.Parent.Components.ProgressBar)
local Theme = require(script.Parent.Theme)
local UpgradeBoards = require(script.Parent.UpgradeBoards)

local RebirthView = {}
local accent = Config.Rebirth.accent
local scale = UDim2.fromScale

function RebirthView.new(parent: Frame, world: boolean?): (Types.ClientState) -> ()
	local textScale = if world then 1.8 else 1
	local function line(instance: Instance, value: string, y: number, height: number, size: number)
		return Kit.text(instance, value, {
			size = scale(0.94, height),
			position = scale(0.03, y),
			textSize = math.round(size * textScale),
		})
	end
	local function points(title: string, x: number): TextLabel
		local slab = Gui.slab(parent, title, scale(0.455, 0.34), scale(x, 0.035), accent)
		line(slab, title, 0.08, 0.27, 18).TextColor3 = Theme.readable(accent)
		return line(slab, "", 0.39, 0.53, 42)
	end
	local balance = Counter.bind(points("REBIRTH POINTS", 0.03), BigNum.zero())
	local gain = Counter.bind(points("POINTS FROM REBIRTH", 0.515), BigNum.zero(), function(value)
		return "+" .. BigNum.format(value)
	end)
	local progress = ProgressBar.new(parent, scale(0.94, 0.115), scale(0.03, 0.41), 24 * textScale)
	line(parent, "Rebirth resets carried Essence and its upgrades.", 0.55, 0.083, 18)
	line(parent, "Keep your Ascension progress and Rebirth upgrades.", 0.64, 0.083, 17)

	local confirming = false
	local preview = 0
	local previewPoints = BigNum.zero()
	local unlocked = false
	local paint: () -> ()
	local action = Button.new(
		parent,
		"REBIRTH x 0",
		scale(0.56, 0.19),
		scale(0.03, 0.775),
		accent,
		function()
			local state = StateController.get()
			if
				not state
				or preview <= 0
				or state.stats.rebirthCount ~= preview
				or not BigNum.eq(state.stats.rebirthPointGain, previewPoints)
			then
				return
			end
			confirming = not confirming
			if not confirming then
				Net.event("Rebirth"):FireServer()
			end
			paint()
		end,
		math.round(29 * textScale)
	)
	action.setEnabled(false)
	local secondary = Button.new(
		parent,
		"UPGRADES",
		scale(0.34, 0.19),
		scale(0.63, 0.775),
		Kit.colors.upgrades,
		function()
			if confirming then
				confirming = false
				paint()
			else
				Navigation.open:Fire("rebirthUpgrades")
			end
		end,
		math.round(23 * textScale)
	)
	secondary.setEnabled(false)
	paint = function()
		local prefix = if confirming then "CONFIRM x " else "REBIRTH x "
		action.label.Text = prefix .. BigNum.format(preview)
		action.setEnabled(preview > 0)
		secondary.label.Text = if confirming then "CANCEL" else "UPGRADES"
		secondary.setEnabled(confirming or unlocked)
	end

	local first = true
	return function(state)
		local data, stats = state.data, state.stats
		local reduced = data.settings.reducedEffects
		local essence, goal = Theme.balance(data, "essence"), stats.rebirthRequirement
		if
			preview ~= stats.rebirthCount or not BigNum.eq(previewPoints, stats.rebirthPointGain)
		then
			confirming = false
		end
		preview, previewPoints = stats.rebirthCount, stats.rebirthPointGain
		unlocked = UpgradeBoards.rebirthUnlocked(data)
		balance(Theme.balance(data, "shards"), first or reduced)
		gain(previewPoints, first or reduced)
		local maxed = data.rebirthsLifetime >= Config.Rebirth.maxCount
		progress.label.Text = if maxed
			then "REBIRTH LIMIT REACHED"
			else BigNum.format(essence) .. " / " .. BigNum.format(goal) .. " ESSENCE FOR 1"
		progress.set(
			if maxed then 1 else Theme.fraction(essence, goal, true),
			accent,
			Theme.readable(accent),
			first or reduced
		)
		paint()
		first = false
	end
end

return RebirthView
