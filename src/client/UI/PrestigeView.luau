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

function PrestigeView.new(parent: Frame): (Types.ClientState) -> ()
	local currency = Theme.currencies.aether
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
		"ASCENSIONS",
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

	local button = Button.new(
		parent,
		"TRANSCEND",
		UDim2.fromScale(0.63, 0.24),
		UDim2.fromScale(0.185, 0.665),
		accent,
		function()
			Net.event("Transcend"):FireServer()
		end,
		52
	)
	button.setEnabled(false)
	local essenceRequirement = BigNum.new(Config.TRANSCEND_ESSENCE_REQUIREMENT)

	return function(state)
		local stats, data = state.stats, state.data
		local tier = Theme.tier(stats.essenceTier)
		local goal = essenceRequirement
		local amount = data.essenceThisAscension
		gain.Text = "+" .. BigNum.format(stats.aetherGain)
		progress.label.Text = BigNum.format(amount) .. " / " .. BigNum.format(goal) .. " ESSENCE"
		progress.set(
			Theme.fraction(amount, goal, true),
			tier.color,
			tier.accent,
			data.settings.reducedEffects
		)

		detail.Text = BigNum.format(data.ascensions)
			.. " / "
			.. BigNum.format(Config.TRANSCEND_MIN_ASCENSIONS)
		detail.TextColor3 = if data.ascensions >= Config.TRANSCEND_MIN_ASCENSIONS
			then Theme.success
			else Theme.text
		button.setEnabled(stats.canTranscend and data.zones.rift == true)
	end
end

return PrestigeView
