--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Scope = require(script.Parent.Scope)
local Gui = require(script.Parent.Components.Gui)

type Price = { currency: Types.CurrencyId, amount: Types.BigNum }
export type NodeState = {
	level: number,
	hidden: boolean,
	locked: boolean,
	buyable: boolean,
	maxed: boolean,
	prices: { Price },
	status: string,
}
export type Tile = {
	surface: SurfaceGui,
	input: TextButton,
	render: (NodeState, number, boolean) -> (),
	pop: (boolean, boolean) -> (),
	animate: (boolean) -> (),
}

local TreeTile = {}
local PULSE = TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

function TreeTile.read(
	def: Types.TreeNodeDef,
	data: Types.PlayerData,
	zone: Types.ZoneId
): NodeState
	local level = data.trees[def.id] or 0
	local hasParent = #def.requires == 0 or level > 0
	for _, id in def.requires do
		hasParent = hasParent or (data.trees[id] or 0) > 0
	end
	local stage = def.galaxyStage or 1
	local locked = not data.zones[zone] or not hasParent or data.galaxy.stage < stage
	local maxed = level >= def.maxLevel
	local prices: { Price } = {}
	if hasParent and not maxed then
		prices = Formulas.treeNodeCost(def, level)
	end
	local totals: { [Types.CurrencyId]: Types.BigNum } = {}
	local affordable = true
	for _, price in prices do
		local amount = BigNum.add(totals[price.currency] or BigNum.zero(), price.amount)
		totals[price.currency] = amount
		affordable = affordable and BigNum.gte(data.currencies[price.currency], amount)
	end
	local status = if maxed
		then "MAXED"
		elseif not data.zones[zone] then "Zone locked"
		elseif not hasParent then "Own a connected parent node"
		elseif data.galaxy.stage < stage then "Requires " .. Config.Space.GALAXY_STAGES[stage].name
		elseif not affordable then "Need more currency"
		else "Tap or press E · Hold or Shift for Max"
	return {
		level = level,
		hidden = not hasParent,
		locked = locked,
		buyable = not locked and not maxed and affordable,
		maxed = maxed,
		prices = prices,
		status = status,
	}
end

function TreeTile.mount(
	gui: PlayerGui,
	slab: BasePart,
	def: Types.TreeNodeDef,
	accent: Color3
): Tile
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Tree_" .. def.id
	surface.Face = Enum.NormalId.Front
	surface.Adornee = slab
	surface.Active = true
	surface.Enabled = false
	surface.LightInfluence = 0
	surface.Brightness = 1.45
	surface.MaxDistance = 145
	surface.CanvasSize = Vector2.new(600, 400)
	surface.ResetOnSpawn = false
	surface.Parent = gui

	local hit = Instance.new("TextButton")
	hit.Name = "Node"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AutoButtonColor = false
	hit.Size = UDim2.fromScale(1, 1)
	hit.Parent = surface
	local card, plate, wash, stroke =
		Gui.slab(hit, "Tile", UDim2.fromScale(0.965, 0.935), UDim2.fromScale(0.5, 0.49), accent)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	local zoom = Gui.scale(card)
	local focus = Gui.stroke(plate, Theme.text, 7, 1)
	local name = Gui.left(
		Gui.text(card, "", UDim2.fromScale(0.68, 0.23), UDim2.fromScale(0.045, 0.10), 56, true)
	)
	local level =
		Gui.text(card, "", UDim2.fromScale(0.24, 0.17), UDim2.fromScale(0.73, 0.125), 28, true)
	local effect =
		Gui.left(Gui.text(card, "", UDim2.fromScale(0.90, 0.21), UDim2.fromScale(0.045, 0.37), 32))
	local divider =
		Gui.frame(card, "Rail", UDim2.fromScale(0.90, 0.014), UDim2.fromScale(0.05, 0.62))
	divider.BackgroundColor3 = accent
	divider.BackgroundTransparency = 0.45
	Gui.gradient(divider, Theme.text, Theme.ink, 0)
	local lock = Icons.new(
		card,
		"locked",
		UDim2.fromScale(0.15, 0.20),
		UDim2.fromScale(0.81, 0.35),
		Theme.muted
	)
	local badge = Gui.left(
		Gui.text(
			card,
			if def.tag then string.upper(def.tag) else "",
			UDim2.fromScale(0.60, 0.092),
			UDim2.fromScale(0.045, 0.022),
			17,
			true
		)
	)
	badge.TextColor3 = Theme.readable(accent)
	local costs = Gui.frame(card, "Costs", UDim2.fromScale(0.90, 0.25), UDim2.fromScale(0.05, 0.67))
	local labels: { TextLabel } = {}
	local costIcons: { Icons.Icon } = {}
	for index, cost in def.costs do
		local width = 1 / #def.costs
		local cell = Gui.frame(
			costs,
			cost.currency,
			UDim2.fromScale(width, 1),
			UDim2.fromScale((index - 1) * width, 0)
		)
		local iconWidth = if #def.costs <= 2 then 0.24 else 0.30
		local color = Theme.currencies[cost.currency].color
		costIcons[index] = Icons.new(
			cell,
			cost.currency,
			UDim2.fromScale(iconWidth, 0.70),
			UDim2.fromScale(0, 0.15),
			color
		)
		labels[index] = Gui.left(
			Gui.text(
				cell,
				"",
				UDim2.fromScale(0.97 - iconWidth, 0.89),
				UDim2.fromScale(iconWidth + 0.03, 0.055),
				35,
				true
			)
		)
	end

	local wanted = false
	local pulsing = false
	local pulse: Tween? = nil
	local bump: Tween? = nil
	local flash: Tween? = nil
	local function animate(allowed: boolean)
		local nextPulse = allowed and wanted
		if nextPulse == pulsing then
			return
		end
		pulsing = nextPulse
		if pulse then
			pulse:Cancel()
		end
		stroke.Transparency = if wanted then 0.15 else 0.46
		if pulsing then
			pulse = Theme.tween(stroke, PULSE, { Transparency = 0.58 })
		end
	end

	Scope.new(surface).onDestroy(function()
		animate(false)
		if bump then
			bump:Cancel()
		end
		if flash then
			flash:Cancel()
		end
	end)

	return {
		surface = surface,
		input = hit,
		animate = animate,
		render = function(state, tier, motion)
			local tint = if state.maxed
				then Theme.gold
				elseif state.buyable or state.level > 0 then accent
				else Theme.line
			name.Text = if state.hidden then "???" else def.name
			name.TextColor3 = if state.hidden then Theme.muted else Theme.readable(tint)
			level.Visible = not state.hidden
			level.Text = if state.maxed
				then "MAXED"
				else string.format("%d / %d", state.level, def.maxLevel)
			level.TextColor3 = Theme.readable(tint)
			effect.Text = if state.hidden then "Locked" else def.description
			effect.Size = UDim2.fromScale(if state.locked then 0.73 else 0.90, 0.21)
			lock.root.Visible = state.locked
			badge.Visible = not state.hidden
			costs.Visible = not state.hidden and not state.maxed
			for index, price in state.prices do
				local color = Theme.currencyColor(price.currency, tier)
				labels[index].TextColor3 = Theme.readable(color)
				labels[index].Text = BigNum.format(price.amount)
				costIcons[index].setColor(color)
			end
			stroke.Color = tint
			divider.BackgroundColor3 = tint
			wash.Color = ColorSequence.new(tint:Lerp(Theme.raised, 0.72), Theme.ink)
			slab.Color = tint:Lerp(Theme.ink, 0.73)
			local changed = wanted ~= state.buyable
			wanted = state.buyable
			animate(motion)
			if changed and not pulsing then
				stroke.Transparency = if wanted then 0.15 else 0.46
			end
		end,
		pop = function(confirmed, reduced)
			if reduced then
				return
			end
			if bump then
				bump:Cancel()
			end
			if flash then
				flash:Cancel()
			end
			focus.Color = if confirmed then Theme.success else Theme.text
			focus.Transparency = 0.16
			zoom.Scale = if confirmed then 1.035 else 0.93
			bump = Theme.tween(zoom, Theme.pop, { Scale = 1 })
			flash = Theme.tween(focus, Theme.soft, { Transparency = 1 })
		end,
	}
end

return TreeTile
