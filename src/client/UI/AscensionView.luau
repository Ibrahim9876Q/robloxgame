--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local ProgressFraction = require(Shared.Util.ProgressFraction)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Button = require(script.Parent.Components.Button)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local ProgressBar = require(script.Parent.Components.ProgressBar)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local AscensionView = {}
local scale = UDim2.fromScale
local accent = Kit.colors.shards

function AscensionView.new(parent: Frame, world: boolean?): (Types.ClientState) -> ()
	local textScale = if world then 1.8 else 1
	local function line(
		instance: Instance,
		value: string,
		y: number,
		height: number,
		size: number
	): TextLabel
		return Kit.text(instance, value, {
			size = scale(0.94, height),
			position = scale(0.03, y),
			textSize = math.round(size * textScale),
		})
	end
	local slab =
		Gui.slab(parent, "PermanentEssenceBoost", scale(0.94, 0.35), scale(0.03, 0.035), accent)
	line(slab, "PERMANENT ESSENCE BOOST", 0.08, 0.27, 20).TextColor3 = Theme.readable(accent)
	local values = Gui.frame(slab, "BoostPreview", scale(0.96, 0.54), scale(0.02, 0.40))
	local current = Gui.frame(values, "CurrentBoost", scale(0.43, 1))
	local nextBoost = Gui.frame(values, "NextBoost", scale(0.43, 1), scale(0.57, 0))
	local arrow =
		Gui.text(values, "→", scale(0.14, 1), scale(0.43, 0), math.round(40 * textScale))
	arrow.Font = Enum.Font.GothamBold
	arrow.TextColor3 = Theme.muted
	local function multiplier(value: Types.BigNum): string
		return "x" .. BigNum.format(value)
	end
	local animate = Counter.bind(line(current, "", 0, 1, 46), BigNum.one(), multiplier)
	local nextValue = line(nextBoost, "", 0, 1, 46)
	nextValue.TextColor3 = Theme.readable(accent)

	local progress = ProgressBar.new(parent, scale(0.94, 0.115), scale(0.03, 0.42), 24 * textScale)
	line(parent, "Ascension resets Essence, its progress and active Rebirths.", 0.56, 0.083, 17)
	line(parent, "Keep Rebirth Points and Rebirth Upgrades.", 0.65, 0.083, 17)
	local action = Button.new(
		parent,
		"ASCEND",
		scale(0.60, 0.19),
		scale(0.20, 0.775),
		accent,
		function()
			Net.event("Ascend"):FireServer()
		end,
		math.round(31 * textScale)
	)
	action.setEnabled(false)

	local first = true
	return function(state)
		local data, stats = state.data, state.stats
		local reduced = data.settings.reducedEffects
		local earned, goal = data.essenceThisAscension, stats.ascendRequirement
		animate(BigNum.new(stats.ascensionMultiplier), first or reduced)
		nextValue.Text = multiplier(BigNum.new(stats.nextAscensionMultiplier))
		progress.label.Text = BigNum.format(earned)
			.. " / "
			.. BigNum.format(goal)
			.. " ESSENCE EARNED"
		progress.set(
			ProgressFraction.ascension(earned, goal),
			accent,
			Theme.readable(accent),
			first or reduced
		)
		action.setEnabled(stats.canAscend)
		first = false
	end
end

return AscensionView
