--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local ProgressBar = require(script.Parent.Components.ProgressBar)

local PrestigeView = {}

local function nextTier(ascensions: number): Types.EssenceTierDef?
	for _, tier in Config.EssenceTiers do
		if tier.ascensionsRequired > ascensions then
			return tier
		end
	end
	return nil
end

function PrestigeView.new(parent: Frame, transcend: boolean): (Types.ClientState) -> ()
	local currency = if transcend then Theme.currencies.aether else Theme.currencies.shards
	local accent = currency.color
	local reward = Gui.slab(
		parent,
		"Reward",
		UDim2.fromScale(0.53, 0.34),
		UDim2.fromScale(0.014, 0.045),
		accent
	)
	local preview = Gui.slab(
		parent,
		"Preview",
		UDim2.fromScale(0.407, 0.34),
		UDim2.fromScale(0.577, 0.045),
		accent
	)
	Gui.text(
		reward,
		string.upper(currency.name) .. " REWARD",
		UDim2.fromScale(0.95, 0.28),
		UDim2.fromScale(0.025, 0.11),
		20,
		true
	).TextColor3 =
		Theme.readable(accent)
	Icons.new(
		reward,
		currency.id,
		UDim2.fromScale(0.18, 0.52),
		UDim2.fromScale(0.12, 0.38),
		Theme.readable(accent)
	)
	local gain = Gui.left(
		Gui.text(reward, "-", UDim2.fromScale(0.69, 0.57), UDim2.fromScale(0.31, 0.35), 70, true)
	)
	gain.TextColor3 = Theme.readable(accent)
	Gui.text(
		preview,
		if transcend then "ASCENSIONS" else "NEXT ESSENCE TIER",
		UDim2.fromScale(0.94, 0.26),
		UDim2.fromScale(0.03, 0.13),
		19,
		true
	).TextColor3 =
		Theme.muted
	local detail =
		Gui.text(preview, "—", UDim2.fromScale(0.94, 0.47), UDim2.fromScale(0.03, 0.40), 33, true)
	local progress =
		ProgressBar.new(parent, UDim2.fromScale(0.94, 0.115), UDim2.fromScale(0.03, 0.48))
	progress.label.Text = "Loading progress…"

	local action = if transcend then "TRANSCEND" else "ASCEND"
	local button = Button.new(
		parent,
		action,
		UDim2.fromScale(0.63, 0.24),
		UDim2.fromScale(0.185, 0.665),
		accent,
		function()
			Net.event(if transcend then "Transcend" else "Ascend"):FireServer()
		end,
		52
	)
	button.setEnabled(false)
	local essenceRequirement = BigNum.new(Config.TRANSCEND_ESSENCE_REQUIREMENT)

	return function(state)
		local stats, data = state.stats, state.data
		local tier = Theme.tier(stats.essenceTier)
		local goal = if transcend then essenceRequirement else stats.ascendRequirement
		local amount = data.essenceThisAscension
		gain.Text = "+" .. BigNum.format(if transcend then stats.aetherGain else stats.shardGain)
		progress.label.Text = BigNum.format(amount) .. " / " .. BigNum.format(goal) .. " ESSENCE"
		progress.set(
			Theme.fraction(amount, goal, true),
			tier.color,
			tier.accent,
			data.settings.reducedEffects
		)

		if transcend then
			detail.Text = BigNum.format(data.ascensions)
				.. " / "
				.. BigNum.format(Config.TRANSCEND_MIN_ASCENSIONS)
			detail.TextColor3 = if data.ascensions >= Config.TRANSCEND_MIN_ASCENSIONS
				then Theme.success
				else Theme.text
			button.setEnabled(stats.canTranscend and data.zones.rift == true)
		else
			local next = nextTier(data.ascensions)
			detail.Text = if next
				then next.name .. "  •  " .. BigNum.format(next.ascensionsRequired) .. " Asc."
				else tier.name .. "  •  MAX"
			detail.TextColor3 = Theme.readable(if next then next.color else tier.color)
			button.setEnabled(stats.canAscend)
		end
	end
end

return PrestigeView
