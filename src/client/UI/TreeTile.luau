--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Milestone = require(script.Parent.Milestone)
local Scope = require(script.Parent.Scope)
local Gui = require(script.Parent.Components.Gui)

type Price = { currency: Types.CurrencyId, amount: Types.BigNum }
export type NodeState = {
	level: number,
	hidden: boolean,
	locked: boolean,
	zoneLocked: boolean,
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
local INK = Color3.fromRGB(21, 25, 45)
local WHITE = Color3.fromRGB(251, 253, 255)
local BOLD = Font.new(Theme.body.Family, Enum.FontWeight.Bold)
local HEAVY = Font.new(Theme.body.Family, Enum.FontWeight.Heavy)
local SLAB_RAISE = 0.57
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
	local zoneLocked = not data.zones[zone]
	local locked = zoneLocked or not hasParent or data.galaxy.stage < stage
	local maxed = level >= def.maxLevel
	local prices: { Price } = {}
	if not locked and not maxed then
		prices = Formulas.treeNodeCost(def, level)
	end
	local totals: { [Types.CurrencyId]: Types.BigNum } = {}
	local affordable = true
	for _, price in prices do
		local amount = BigNum.add(totals[price.currency] or BigNum.zero(), price.amount)
		totals[price.currency] = amount
		affordable = affordable and BigNum.gte(data.currencies[price.currency], amount)
	end
	local requirement = Theme.zones[zone].requirement
	local _, progress, met = Milestone.read(data, requirement)
	local status = if zoneLocked
		then Milestone.label(requirement) .. (if met then "" else " · " .. progress)
		elseif maxed then "MAXED"
		elseif not hasParent then "Own a connected parent node"
		elseif data.galaxy.stage < stage then "Requires " .. Config.Space.GALAXY_STAGES[stage].name
		elseif not affordable then "Need more currency"
		else "Tap or press E · Hold or Shift for Max"
	return {
		level = level,
		hidden = not hasParent,
		locked = locked,
		zoneLocked = zoneLocked,
		buyable = not locked and not maxed and affordable,
		maxed = maxed,
		prices = prices,
		status = status,
	}
end

local function inkText(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	maxText: number,
	heavy: boolean
): TextLabel
	local label = Gui.left(Gui.text(parent, text, size, position, maxText))
	label.FontFace = if heavy then HEAVY else BOLD
	label.TextColor3 = INK
	label.TextWrapped = false
	label.TextScaled = true
	return label
end

function TreeTile.slab(
	parent: Instance,
	floor: CFrame,
	size: Vector2,
	id: string,
	accent: Color3
): (Part, Part)
	local center, up = floor.Position, floor.UpVector
	local part = Instance.new("Part")
	part.Name = id
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.LocalTransparencyModifier = 1
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = accent
	part.Size = Vector3.new(size.X, size.Y, 0.54)
	-- The front face points up and the artwork reads upright from the entrance.
	part.CFrame = CFrame.lookAt(center + up * SLAB_RAISE, center + up * 2, floor.LookVector)
	part.Parent = parent

	local underlight = Instance.new("Part")
	underlight.Name = "LitPlinth"
	underlight.Anchored = true
	underlight.CanCollide = false
	underlight.CanTouch = false
	underlight.CanQuery = false
	underlight.CastShadow = false
	underlight.Material = Enum.Material.Neon
	underlight.Color = accent
	underlight.LocalTransparencyModifier = 1
	underlight.Size = Vector3.new(size.X + 0.40, size.Y + 0.40, 0.24)
	underlight.CFrame = part.CFrame * CFrame.new(0, 0, SLAB_RAISE - 0.23)
	underlight.Parent = part
	return part, underlight
end

function TreeTile.mount(
	slab: BasePart,
	underlight: BasePart,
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
	surface.Brightness = 1.1
	surface.MaxDistance = 145
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(600, math.round(600 * slab.Size.Y / slab.Size.X))
	surface.ResetOnSpawn = false

	local hit = Instance.new("TextButton")
	hit.Name = "Node"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AutoButtonColor = false
	hit.Size = UDim2.fromScale(1, 1)
	hit.Parent = surface

	local card = Gui.frame(hit, "Glass", UDim2.fromScale(0.90, 0.86), UDim2.fromScale(0.5, 0.5))
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.BackgroundColor3 = WHITE
	Gui.corner(card, 21)
	local wash = Gui.gradient(card, WHITE, accent, 74)
	local stroke = Gui.stroke(card, accent, 15)
	local zoom = Gui.scale(card)
	local focus = Gui.stroke(card, WHITE, 8, 1)

	local name =
		inkText(card, "", UDim2.fromScale(0.66, 0.25), UDim2.fromScale(0.04, 0.035), 82, true)
	local badge: TextLabel? = nil
	if def.tag then
		badge = inkText(
			card,
			string.upper(def.tag),
			UDim2.fromScale(0.71, 0.09),
			UDim2.fromScale(0.04, 0.01),
			26,
			true
		)
	end
	local level =
		inkText(card, "", UDim2.fromScale(0.24, 0.19), UDim2.fromScale(0.72, 0.07), 54, true)
	level.TextXAlignment = Enum.TextXAlignment.Right
	local field =
		Gui.frame(card, "EffectPanel", UDim2.fromScale(0.924, 0.26), UDim2.fromScale(0.038, 0.31))
	field.BackgroundColor3 = WHITE
	Gui.corner(field, 14)
	local fieldWash = Gui.gradient(field, WHITE, WHITE, 0)
	local effect =
		inkText(field, "", UDim2.fromScale(0.92, 0.86), UDim2.fromScale(0.04, 0.07), 59, false)
	local lock =
		Icons.new(card, "locked", UDim2.fromScale(0.15, 0.19), UDim2.fromScale(0.81, 0.07), INK)
	local footer =
		inkText(card, "", UDim2.fromScale(0.92, 0.23), UDim2.fromScale(0.04, 0.67), 47, true)
	local costs = Gui.frame(card, "Costs", UDim2.fromScale(0.92, 0.36), UDim2.fromScale(0.04, 0.60))
	local labels: { TextLabel } = {}
	local costIcons: { Icons.Icon } = {}
	local twoRows = #def.costs > 2
	for index, cost in def.costs do
		local width = if #def.costs == 1 then 1 else 0.5
		local height = if twoRows then 0.47 else 0.90
		local col = (index - 1) % 2
		local row = math.floor((index - 1) / 2)
		local cell = Gui.frame(
			costs,
			cost.currency,
			UDim2.fromScale(width - 0.025, height),
			UDim2.fromScale(col * 0.5, row * 0.5 + 0.015)
		)
		local chip = Gui.frame(
			cell,
			"CurrencyTint",
			UDim2.fromScale(if width == 1 then 0.18 else 0.27, 0.90),
			UDim2.fromScale(0, 0.05)
		)
		chip.BackgroundColor3 = INK
		Gui.corner(chip, 10)
		local color = Theme.currencies[cost.currency].color
		local iconFrame = Icons.new(
			chip,
			cost.currency,
			UDim2.fromScale(0.82, 0.85),
			UDim2.fromScale(0.5, 0.5),
			color
		)
		iconFrame.root.AnchorPoint = Vector2.new(0.5, 0.5)
		costIcons[index] = iconFrame
		local start = if width == 1 then 0.21 else 0.31
		labels[index] = inkText(
			cell,
			"",
			UDim2.fromScale(1 - start, 1),
			UDim2.fromScale(start, 0),
			if twoRows then 44 else 58,
			true
		)
	end

	local lastTint: Color3? = nil
	local lastLocked: boolean? = nil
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
		stroke.Transparency = 0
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
			local tint = if state.maxed then Theme.gold else accent
			name.Text = if state.hidden then "???" else def.name
			if badge then
				badge.Visible = not state.hidden
				name.Position = UDim2.fromScale(0.04, if state.hidden then 0.035 else 0.096)
				name.Size = UDim2.fromScale(0.66, if state.hidden then 0.25 else 0.19)
			end
			level.Visible = not state.locked and not state.maxed
			level.Text = string.format("%d / %d", state.level, def.maxLevel)
			effect.Text = if state.hidden then "Own a linked node" else def.description
			lock.root.Visible = state.locked
			footer.Visible = state.locked or state.maxed
			footer.Text = if state.zoneLocked
				then state.status
				elseif state.maxed then string.format(
					"MAXED   %d / %d",
					state.level,
					def.maxLevel
				)
				else state.status
			costs.Visible = not state.locked and not state.maxed
			for index, price in state.prices do
				local color = Theme.currencyColor(price.currency, tier)
				labels[index].Text = BigNum.format(price.amount)
				costIcons[index].setColor(color)
			end
			if lastTint ~= tint or lastLocked ~= state.locked then
				lastTint, lastLocked = tint, state.locked
				local border = tint:Lerp(INK, if state.locked then 0.50 else 0.25)
				local upper = if state.locked
					then WHITE:Lerp(border, 0.36)
					else WHITE:Lerp(tint, 0.13)
				local lower = if state.locked
					then WHITE:Lerp(border, 0.55)
					else WHITE:Lerp(tint, 0.38)
				stroke.Color = border
				wash.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, upper:Lerp(WHITE, 0.36)),
					ColorSequenceKeypoint.new(0.30, upper),
					ColorSequenceKeypoint.new(1, lower),
				})
				fieldWash.Color =
					ColorSequence.new(lower:Lerp(border, 0.25), upper:Lerp(border, 0.16))
				slab.Color = border:Lerp(WHITE, 0.30)
				underlight.Color = tint:Lerp(INK, if state.locked then 0.42 else 0.12)
			end
			wanted = state.buyable
			animate(motion)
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
