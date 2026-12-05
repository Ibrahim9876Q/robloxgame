--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local RuneFormulas = require(Shared.RuneFormulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Milestone = require(script.Parent.Milestone)
local Glyphs = require(script.Parent.Kit.Glyphs)
local StatNames = require(script.Parent.StatNames)

local Cards = {}
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(2, 2, 5)
local GRAY = Color3.fromRGB(149, 150, 155)
local STAT_COLORS: { [string]: Color3 } = {
	essenceMult = Color3.fromRGB(153, 221, 246),
	shardMult = Color3.fromRGB(246, 132, 212),
	runeLuck = Color3.fromRGB(139, 243, 38),
	runeBulk = Color3.fromRGB(213, 99, 240),
	runeSpeed = Color3.fromRGB(252, 75, 104),
	titleLuck = Color3.fromRGB(148, 233, 124),
	spawnSpeed = Color3.fromRGB(153, 169, 255),
	collectRange = Color3.fromRGB(186, 229, 152),
	aetherMult = Kit.colors.aether,
	cometMult = Kit.colors.cometShards,
	energyMult = Kit.colors.energy,
	galaxyFeedMult = Kit.colors.stardust,
	moonstoneMult = Kit.colors.moonstone,
	nebulaMult = Kit.colors.nebulaGas,
	quasarMult = Kit.colors.quasarCores,
	runeDustMult = Kit.colors.runeDust,
	solarMult = Kit.colors.solarFlux,
	starCapacity = Kit.colors.stardust,
	stardustMult = Kit.colors.stardust,
	starlightMult = Kit.colors.starlight,
	starSpawnSpeed = Kit.colors.stardust,
	voidMult = Kit.colors.voidMatter,
}

local function label(
	parent: Frame,
	value: string,
	y: number,
	h: number,
	color: Color3,
	max: number
): TextLabel
	return Kit.text(parent, value, {
		size = UDim2.fromScale(0.94, h),
		position = UDim2.fromScale(0.03, y),
		colors = { color:Lerp(WHITE, 0.26), color },
		stroke = if max >= 20 then 2 else 1.5,
		textSize = max,
	})
end

local function panel(parent: Instance, size: UDim2, pos: UDim2, color: Color3): Frame
	local root = Kit.panel(parent, { size = size, position = pos, border = color, fill = BLACK })
	local rim = root:FindFirstChildOfClass("UIStroke")
	if rim then
		rim.Color = BLACK:Lerp(color, 0.56)
	end
	local fill = Gui.gradient(root, BLACK:Lerp(color, 0.34), BLACK:Lerp(color, 0.13))
	fill.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, BLACK:Lerp(color, 0.37)),
		ColorSequenceKeypoint.new(0.52, BLACK:Lerp(color, 0.22)),
		ColorSequenceKeypoint.new(1, BLACK:Lerp(color, 0.09)),
	})
	return root
end

local function emblem(root: Frame, color: Color3, y: number, height: number): UIGradient
	local tile = Gui.frame(root, "RuneSeal", UDim2.fromScale(0.57, height), UDim2.fromScale(0.5, y))
	tile.AnchorPoint = Vector2.new(0.5, 0)
	Gui.square(tile)
	local fill, rim = Gui.panelFace(tile, color, BLACK)
	rim.Color = BLACK:Lerp(color, 0.64)
	Glyphs.draw(
		tile,
		"runes",
		UDim2.fromScale(0.77, 0.77),
		UDim2.fromScale(0.115, 0.115),
		color:Lerp(WHITE, 0.26)
	)
	return fill
end

local function stat(parent: Frame, title: string, x: number): TextLabel
	local cell = Gui.frame(parent, title, UDim2.fromScale(0.455, 1), UDim2.fromScale(x, 0))
	Gui.panelFace(cell, Color3.fromRGB(55, 60, 85), BLACK)
	label(cell, title, 0.05, 0.33, GRAY, 14)
	return label(cell, "", 0.36, 0.59, WHITE, 22)
end

function Cards.rune(
	parent: Frame,
	def: Types.RuneDef
): (Frame, (number, number, boolean, boolean) -> ())
	local tier = Catalog.tiers[Catalog.tier(def)]
	local color = Kit.colors[string.lower(tier.name)] or tier.color
	local root = panel(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), color)
	root.Name = def.id
	local name = label(root, "???", 0.022, 0.105, color, 24)
	local rarity = label(root, tier.name, 0.125, 0.082, color:Lerp(WHITE, 0.42), 16)
	rarity.FontFace = Kit.font("Bold")
	local seal = emblem(root, color, 0.23, 0.305)
	local badge = panel(root, UDim2.fromScale(0.22, 0.102), UDim2.fromScale(0.75, 0.345), color)
	badge.Name = "MaxBadge"
	label(badge, "MAX", 0, 1, color, 17)
	badge.Visible = false

	local boosts =
		Gui.frame(root, "Boosts", UDim2.fromScale(0.94, 0.236), UDim2.fromScale(0.03, 0.55))
	Gui.panelFace(boosts, color, BLACK)
	local mystery = label(boosts, "???", 0.17, 0.66, WHITE, 20)
	local boostLabels: { TextLabel } = {}
	local lineHeight = 0.89 / #def.boosts
	for index, boost in def.boosts do
		local statColor = STAT_COLORS[boost.stat] or WHITE
		local height = math.min(0.57, lineHeight)
		local y = 0.5 - height * #def.boosts / 2
		boostLabels[index] = label(boosts, "", y + (index - 1) * height, height, statColor, 17)
	end

	local footer =
		Gui.frame(root, "Figures", UDim2.fromScale(0.94, 0.178), UDim2.fromScale(0.03, 0.802))
	local count = stat(footer, "OWNED", 0)
	local cap = RuneFormulas.runeCapCount(def)
	local capText = string.format("%.0f", cap)
	local tweenCount = Counter.bind(count, BigNum.zero(), function(value)
		local amount = BigNum.toNumber(value)
		if amount < 1 then
			return "0"
		end
		local owned = if amount < 1e6
			then string.format("%d", math.floor(amount + 1e-6))
			else BigNum.format(value)
		return owned .. " / " .. capText
	end)
	local chance = stat(footer, "CHANCE", 0.545)
	local lastCount: number? = nil
	local lastChance: number? = nil
	local lastAvailable: boolean? = nil
	local lastReduced = false
	return root,
		function(owned, probability, available, reduced)
			if lastCount ~= owned or lastAvailable ~= available then
				tweenCount(
					BigNum.new(owned),
					reduced or lastCount == nil or lastCount == 0 or owned == 0
				)
				lastCount, lastAvailable = owned, available
				local discovered = owned > 0
				name.Text = Catalog.displayName(def, owned)
				mystery.Visible = not discovered
				badge.Visible = discovered and owned >= cap
				rarity.Text = string.upper(tier.name)
					.. (if available or discovered then "" else " / MILESTONE")
				seal.Color = ColorSequence.new(
					BLACK:Lerp(color, if discovered then 0.64 else 0.34),
					BLACK:Lerp(color, 0.12)
				)
				for index, boost in def.boosts do
					local boostLabel = boostLabels[index]
					boostLabel.Visible = discovered
					if discovered then
						boostLabel.Text = (if boost.kind == "add" then "+" else "x")
							.. BigNum.format(Formulas.runeBoost(def, boost, owned))
							.. " "
							.. string.upper(StatNames[boost.stat])
					else
						boostLabel.Text = ""
					end
				end
			elseif reduced and not lastReduced then
				tweenCount(BigNum.new(owned), true)
			end
			lastReduced = reduced
			if lastChance ~= probability then
				lastChance = probability
				chance.Text = Catalog.chance(probability)
			end
		end
end

function Cards.locked(parent: Frame, altar: Types.RuneAltarDef): (Types.ClientState) -> ()
	local root = panel(parent, UDim2.fromScale(0.49, 1), UDim2.fromScale(0.5, 0), altar.color)
	root.Name = "AltarRequirement"
	root.AnchorPoint = Vector2.new(0.5, 0)
	emblem(root, altar.color, 0.22, 0.37)
	label(root, string.upper(altar.name), 0.035, 0.14, altar.color, 28)
	local requirement =
		label(root, string.upper(Milestone.label(altar.requirement)), 0.63, 0.19, altar.color, 22)
	requirement.TextWrapped = true
	local progress = label(root, "", 0.84, 0.12, WHITE, 22)
	return function(state)
		local _, value = Milestone.read(state.data, altar.requirement)
		if progress.Text ~= value then
			progress.Text = value
		end
	end
end

return Cards
