--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local Button = require(script.Parent.Components.Button)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local ProgressBar = require(script.Parent.Components.ProgressBar)
local Theme = require(script.Parent.Theme)

local RebirthView = {}
local accent = Config.Rebirth.accent
local scale = UDim2.fromScale
local ESSENCE: Types.CurrencyId = "essence"

function RebirthView.new(parent: Frame, world: boolean?): (Types.ClientState) -> ()
	local textScale = if world then 1.8 else 1
	local function line(instance: Instance, value: string, y: number, height: number, size: number)
		return Kit.text(instance, value, {
			size = scale(0.94, height),
			position = scale(0.03, y),
			textSize = math.round(size * textScale),
		})
	end
	local function reward(name: string, x: number)
		local slab = Gui.slab(parent, name, scale(0.455, 0.34), scale(x, 0.031), accent)
		line(slab, name, 0.07, 0.28, 20).TextColor3 = Theme.readable(accent)
		return line(slab, "", 0.39, 0.52, 46)
	end

	local current = reward("CURRENT ESSENCE BOOST", 0.03)
	local nextValue = reward("AFTER REBIRTH", 0.515)
	local animate = Counter.bind(current, BigNum.one(), function(value)
		return "x" .. BigNum.format(value)
	end)
	local progress = ProgressBar.new(parent, scale(0.94, 0.114), scale(0.03, 0.414), 26 * textScale)
	line(parent, "Resets your Essence and Essence upgrades.", 0.55, 0.082, 19)
	line(parent, "Keep Ascension progress. This boost lasts until you Ascend.", 0.633, 0.08, 17)
	local action = Button.new(
		parent,
		"REBIRTH",
		scale(0.56, 0.20),
		scale(0.22, 0.768),
		accent,
		function()
			Net.event("Rebirth"):FireServer()
		end,
		math.round(31 * textScale)
	)
	action.setEnabled(false)
	local shown: number? = nil

	return function(state)
		local data = state.data
		local count = data.rebirths
		local reduced = data.settings.reducedEffects
		local essence = data.currencies[ESSENCE]
		local goal = Formulas.rebirthRequirement(count)
		animate(BigNum.new(Formulas.rebirthMultiplier(count)), shown == nil or reduced)
		if count ~= shown then
			shown = count
			nextValue.Text = "x" .. BigNum.format(Formulas.rebirthMultiplier(count + 1))
			action.label.Text = "REBIRTH " .. BigNum.format(count + 1)
		end
		progress.label.Text = BigNum.format(essence) .. " / " .. BigNum.format(goal) .. " ESSENCE"
		progress.set(Theme.fraction(essence, goal, true), accent, Theme.readable(accent), reduced)
		action.setEnabled(BigNum.gte(essence, goal))
	end
end

return RebirthView
