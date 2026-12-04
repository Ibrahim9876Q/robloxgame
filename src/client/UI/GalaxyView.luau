--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local BigNum = require(Shared.Util.BigNum)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Character = require(script.Parent.Parent.Controllers.CharacterController)

local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local WorldContext = require(script.Parent.WorldContext)
local Icons = require(script.Parent.Icons)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local ProgressBar = require(script.Parent.Components.ProgressBar)
local Navigation = require(script.Parent.Navigation)

local GalaxyView = {}
local accent = Theme.zones.starfall_isle.accent
local quasar = Theme.currencies.quasarCores

function GalaxyView.new(parent: Frame, world: boolean?): (Types.ClientState) -> ()
	local card = Gui.tintedSlab(
		parent,
		"GalaxyStatus",
		UDim2.fromScale(0.98, 0.68),
		UDim2.fromScale(0.01, 0),
		accent,
		false
	)
	Icons.new(card, "galaxy", UDim2.fromScale(0.16, 0.42), UDim2.fromScale(0.035, 0.075), accent)
	local stage = Gui.left(
		Gui.text(
			card,
			"",
			UDim2.fromScale(if world then 0.52 else 0.73, 0.26),
			UDim2.fromScale(0.20, 0.095),
			44,
			true
		)
	)
	local level = Gui.left(
		Gui.text(
			card,
			"",
			UDim2.fromScale(if world then 0.52 else 0.73, 0.17),
			UDim2.fromScale(0.20, 0.37),
			27
		)
	)
	level.TextColor3 = Theme.readable(accent)
	if world then
		Button.new(
			card,
			"OPEN GALAXY",
			UDim2.fromScale(0.235, 0.38),
			UDim2.fromScale(0.735, 0.12),
			accent,
			function()
				Navigation.open:Fire("galaxy")
			end,
			24
		)
	end
	local progress = ProgressBar.new(card, UDim2.fromScale(0.90, 0.19), UDim2.fromScale(0.05, 0.59))
	local hint =
		Gui.left(Gui.text(card, "", UDim2.fromScale(0.90, 0.13), UDim2.fromScale(0.05, 0.82), 22))
	hint.TextColor3 = Theme.muted

	local reward = Gui.tintedSlab(
		parent,
		"EvolutionReward",
		UDim2.fromScale(0.50, 0.28),
		UDim2.fromScale(0.01, 0.705),
		quasar.color,
		false
	)
	Icons.new(
		reward,
		quasar.id,
		UDim2.fromScale(0.20, 0.66),
		UDim2.fromScale(0.035, 0.17),
		quasar.color
	)
	local rewardHeading = Gui.left(
		Gui.text(
			reward,
			"EVOLUTION REWARD",
			UDim2.fromScale(0.74, 0.30),
			UDim2.fromScale(0.23, 0.12),
			15,
			true
		)
	)
	rewardHeading.TextColor3 = Theme.muted
	local rewardText = Gui.left(
		Gui.text(reward, "", UDim2.fromScale(0.72, 0.39), UDim2.fromScale(0.23, 0.43), 22, true)
	)

	local evolve = Button.new(
		parent,
		"EVOLVE",
		UDim2.fromScale(0.23, 0.28),
		UDim2.fromScale(0.76, 0.705),
		accent,
		function()
			Net.event("EvolveGalaxy"):FireServer()
		end,
		23
	)
	local feed = Button.new(
		parent,
		"FEED",
		UDim2.fromScale(0.23, 0.28),
		UDim2.fromScale(0.52, 0.705),
		accent,
		function()
			Net.event("FeedGalaxy"):FireServer()
		end,
		23
	)
	feed.setEnabled(false)
	evolve.setEnabled(false)

	local capped, finalStage, hasDust, canEvolve = false, false, false, false
	local function refreshActions()
		local root = Character.getRoot(Players.LocalPlayer.Character)
		local pad = WorldContext.part("Pads", "GalaxyFeed")
		local onPad = root ~= nil and pad ~= nil and Character.isStandingOnPad(root, pad)
		local inStarfall = root ~= nil and WorldContext.inZone(root.Position, "starfall_isle")
		feed.setEnabled(not capped and hasDust and onPad)
		evolve.setEnabled(canEvolve and inStarfall)
		hint.Text = if capped
			then (if finalStage
				then "Your galaxy has reached its final form."
				elseif inStarfall then "Evolve to advance to the next stage."
				else "Visit Starfall Isle to evolve.")
			else "Stardust feeds automatically inside the Galaxy Core ring."
	end
	if not world then
		local elapsed = 0
		Scope.new(parent).add(RunService.Heartbeat:Connect(function(delta)
			elapsed += delta
			if elapsed >= 0.20 then
				elapsed = 0
				refreshActions()
			end
		end))
	end

	local lastState: Types.ClientState? = nil
	return function(state)
		if state == lastState then
			refreshActions()
			return
		end
		lastState = state
		local galaxy = state.data.galaxy
		local def = Config.Space.GALAXY_STAGES[galaxy.stage]
		if not def then
			return
		end
		capped = galaxy.level >= def.maxLevel
		finalStage = galaxy.stage >= #Config.Space.GALAXY_STAGES
		local unlocked = state.data.zones.starfall_isle == true
		canEvolve = unlocked and capped and not finalStage
		hasDust = unlocked and BigNum.gt(Theme.balance(state.data, "stardust"), BigNum.zero())
		local goal = Formulas.galaxyLevelXp(galaxy.stage, galaxy.level)
		stage.Text = def.name
		level.Text = string.format("Level %d / %d", galaxy.level, def.maxLevel)
		progress.label.Text = if capped
			then (if finalStage then "GALAXY MAXED" else "READY TO EVOLVE")
			else BigNum.format(galaxy.xp) .. " / " .. BigNum.format(goal) .. " XP"
		progress.set(
			if capped then 1 else Theme.fraction(galaxy.xp, goal),
			accent,
			quasar.color,
			state.data.settings.reducedEffects
		)
		rewardText.Text = if finalStage
			then "Final stage"
			else "+" .. BigNum.format(state.stats.space.quasarPerEvolve) .. " " .. quasar.name
		refreshActions()
	end
end

return GalaxyView
