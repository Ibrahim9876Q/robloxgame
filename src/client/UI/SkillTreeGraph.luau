--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local TreePurchase = require(Shared.TreePurchase)
local Types = require(Shared.Types)

local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local Kit = require(script.Parent.Kit)
local Artwork = require(script.Parent.SkillTreeArtwork)
local Camera = require(script.Parent.SkillTreeCamera)
local Milestone = require(script.Parent.Milestone)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local WorldContext = require(script.Parent.WorldContext)
local effectText = require(script.Parent.UpgradeEffectText)

local Graph = {}
export type Controls = Camera.Controls
type Snapshot = Types.ClientState
type NodeDef = Types.TreeNodeDef
type Node = {
	def: NodeDef,
	position: Vector2,
	color: Color3,
	button: GuiButton?,
	level: number?,
	locked: boolean?,
}
type Branch = { line: Frame, parent: string }
local HEX = 80
local HOLD = 0.46
local INK = Color3.fromRGB(13, 9, 18)
local WHITE = Color3.fromRGB(255, 255, 255)
local SCALE = UDim2.fromScale
local OFFSET = UDim2.fromOffset

local currencies: { [Types.CurrencyId]: Types.CurrencyDef } = {}
for _, currency in Config.Currencies do
	currencies[currency.id] = currency
end

local effectColors: { [Types.StatId]: Color3 } = {
	essenceMult = Kit.colors.essence,
	stardustMult = Kit.colors.stardust,
	moonstoneMult = Kit.colors.moonstone,
	nebulaMult = Kit.colors.nebulaGas,
	cometMult = Kit.colors.cometShards,
	solarMult = Kit.colors.solarFlux,
	voidMult = Kit.colors.voidMatter,
	starlightMult = Kit.colors.starlight,
	quasarMult = Kit.colors.quasarCores,
	starSpawnSpeed = Color3.fromRGB(175, 245, 58),
	starCapacity = Color3.fromRGB(125, 215, 255),
	galaxyFeedMult = Color3.fromRGB(194, 100, 255),
	mineSpeed = Color3.fromRGB(255, 183, 58),
	siphonRange = Color3.fromRGB(97, 240, 190),
	cometFrequency = Color3.fromRGB(131, 155, 255),
	collectRange = Color3.fromRGB(255, 85, 109),
	auraPower = Color3.fromRGB(246, 115, 211),
}

local function center(def: NodeDef): Vector2
	-- Flat-top axial coordinates give odd columns a half-row stagger.
	local q = def.grid.X
	local r = def.grid.Y - math.ceil(q / 2)
	return Vector2.new(q * 81, (r + q / 2) * 74)
end

local function inRange(tree: Types.TreeId, lastRow: number): boolean
	local anchor = WorldContext.part("Trees", tree)
	local position = WorldContext.position(Players.LocalPlayer)
	if not anchor or not position then
		return false
	end
	local depth = lastRow * Config.Space.TREE_TILE_SPACING.Y
	local purchaseCenter = anchor.Position + anchor.CFrame.LookVector * (depth / 2)
	return (position - purchaseCenter).Magnitude <= Config.Space.TREE_BUY_RANGE
end

local function status(
	state: Snapshot,
	def: NodeDef,
	zone: Types.ZoneDef,
	nodes: { [string]: Node }
): (string?, boolean)
	if not state.data.zones[zone.id] then
		return Milestone.label(zone.requirement), true
	end
	local stage = def.galaxyStage or 1
	if state.data.galaxy.stage < stage then
		return "Requires " .. Config.Space.GALAXY_STAGES[stage].name, true
	end
	if (state.data.trees[def.id] or 0) >= def.maxLevel then
		return "MAXED", false
	end
	if #def.requires == 0 then
		return nil, false
	end
	local names: { string } = {}
	for _, id in def.requires do
		if (state.data.trees[id] or 0) >= 1 then
			return nil, false
		end
		local parent = nodes[id]
		if parent then
			table.insert(names, parent.def.name)
		end
	end
	return "Requires " .. table.concat(names, " or "), true
end

local function tooltip(
	parent: Frame,
	zone: Types.ZoneDef,
	lastRow: number,
	nodes: { [string]: Node }
): (Snapshot, Node?) -> ()
	local card = Kit.panel(parent, {
		size = SCALE(1, 1),
		position = SCALE(0, 0),
		border = Kit.colors.tree,
		fill = INK,
	})
	card.Name = "NodeDetails"
	card.ZIndex = 3
	card.Active = false
	local rim = card:FindFirstChildOfClass("UIStroke")
	local name = Kit.text(card, "", {
		size = SCALE(0.90, 0.19),
		position = SCALE(0.05, 0.045),
		textSize = 30,
		align = Enum.TextXAlignment.Left,
	})
	local description = Kit.text(card, "", {
		size = SCALE(0.90, 0.14),
		position = SCALE(0.05, 0.245),
		textSize = 22,
		align = Enum.TextXAlignment.Left,
	})
	description.FontFace = Kit.font("Bold")
	Kit.divider(
		card,
		{ width = UDim.new(0.90, 0), position = SCALE(0.5, 0.41), color = Kit.colors.tree }
	)
	local costLabels: { TextLabel } = {}
	local maxCosts = 0
	for _, node in nodes do
		maxCosts = math.max(maxCosts, #node.def.costs)
	end
	for index = 1, maxCosts do
		costLabels[index] = Kit.text(card, "", {
			size = SCALE(0.90, 0.125),
			position = SCALE(0.05, 0.438 + (index - 1) * 0.124),
			textSize = 18,
			align = Enum.TextXAlignment.Left,
		})
	end
	local message = Kit.text(card, "", {
		size = SCALE(0.90, 0.15),
		position = SCALE(0.05, 0.83),
		textSize = 18,
		align = Enum.TextXAlignment.Left,
	})
	message.FontFace = Kit.font("Bold")
	return function(state, node)
		description.Visible = node ~= nil
		if not node then
			name.Text = "Select a node"
			name.TextColor3 = WHITE
			message.Text = ""
			if rim then
				rim.Color = Kit.colors.tree
			end
			for _, label in costLabels do
				label.Visible = false
			end
			return
		end
		local def = node.def
		local level = state.data.trees[def.id] or 0
		local prices = if level >= def.maxLevel then {} else Formulas.treeNodeCost(def, level)
		local text, locked = status(state, def, zone, nodes)
		if not text then
			local affordable = TreePurchase.plan(state.data, def, "one") > 0
			text = if not inRange(def.tree, lastRow)
				then "Visit " .. zone.name .. " to buy"
				elseif not affordable then "Need more currency"
				else "Click to buy · Hold or Shift for Max"
		end
		if rim then
			rim.Color = node.color
		end
		name.Text = def.name
		name.TextColor3 = node.color:Lerp(WHITE, 0.3)
		description.Text = effectText(def.effect, level, def.maxLevel)
		for index, label in costLabels do
			local price = prices[index]
			label.Visible = price ~= nil
			if price then
				label.Text = BigNum.format(price.amount) .. " " .. currencies[price.currency].name
				label.TextColor3 = Kit.colors[price.currency] or currencies[price.currency].color
			end
		end
		message.Text = text or ""
		message.TextColor3 = if locked then Color3.fromRGB(245, 150, 163) else WHITE
	end
end

function Graph.mount(
	field: Frame,
	inspector: Frame,
	defs: { NodeDef },
	zone: Types.ZoneDef
): ((Snapshot) -> (), Camera.Controls)
	local nodes: { [string]: Node } = {}
	local branches: { Branch } = {}
	local lastRow = 0
	local minX, minY = math.huge, math.huge
	local maxX, maxY = -math.huge, -math.huge
	for _, def in defs do
		local position = center(def)
		nodes[def.id] = {
			def = def,
			position = position,
			color = effectColors[def.effect.stat] or zone.accent,
		}
		minX, minY = math.min(minX, position.X), math.min(minY, position.Y)
		maxX, maxY = math.max(maxX, position.X), math.max(maxY, position.Y)
		lastRow = math.max(lastRow, def.grid.Y)
	end
	local margin = HEX * 0.65
	local origin = Vector2.new(minX - margin, minY - margin)
	local bounds = Vector2.new(maxX + margin, maxY + margin) - origin
	local canvas = Gui.frame(field, "Honeycomb", OFFSET(bounds.X, bounds.Y))
	local camera = Camera.mount(field, canvas, bounds)
	for _, node in nodes do
		node.position -= origin
	end
	for _, def in defs do
		local node = nodes[def.id]
		for _, id in def.requires do
			local parent = nodes[id]
			if parent then
				local offset = node.position - parent.position
				local mid = parent.position:Lerp(node.position, 0.5)
				local line = Gui.frame(
					canvas,
					"Branch",
					OFFSET(math.round(offset.Magnitude), 5),
					OFFSET(math.round(mid.X), math.round(mid.Y))
				)
				line.AnchorPoint = Vector2.new(0.5, 0.5)
				line.Rotation = math.deg(math.atan2(offset.Y, offset.X))
				line.BackgroundColor3 = node.color
				table.insert(branches, { line = line, parent = id })
			end
		end
	end
	local setTooltip = tooltip(inspector, zone, lastRow, nodes)
	local latest: Snapshot? = nil
	local focused: Node? = nil
	local selected: Node? = nil
	local requestAt = 0
	local remote = Net.event("BuyTreeNode")

	local function show(node: Node?)
		focused = node
		local state = latest
		if state then
			setTooltip(state, node or selected)
		end
	end

	local function paint(node: Node, level: number, locked: boolean)
		local previous = node.button
		local wasGuiSelected = previous ~= nil and GuiService.SelectedObject == previous
		if previous then
			previous:Destroy()
		end
		local def = node.def
		local nodeButton = Artwork.node(
			canvas,
			HEX,
			def.effect.stat,
			if locked then node.color:Lerp(INK, 0.36) else node.color,
			string.format("%d/%d", level, def.maxLevel),
			level >= def.maxLevel
		)
		nodeButton.Name = def.id
		nodeButton.AnchorPoint = Vector2.new(0.5, 0.5)
		nodeButton.Position = OFFSET(node.position.X, node.position.Y)
		nodeButton.ZIndex = 2
		if wasGuiSelected then
			GuiService.SelectedObject = nodeButton
		end
		node.button, node.level, node.locked = nodeButton, level, locked

		local nodeScope = Scope.new(nodeButton)
		local pop = Gui.scale(nodeButton)
		local spring: Tween? = nil
		local hovering = false
		local startedAt: number? = nil
		local pressedInput: InputObject? = nil
		local function move(size: number)
			if spring then
				spring:Cancel()
			end
			if Theme.reduced() then
				pop.Scale = 1
			else
				spring =
					Theme.tween(pop, TweenInfo.new(0.13, Enum.EasingStyle.Back), { Scale = size })
			end
		end
		nodeScope.onDestroy(function()
			if spring then
				spring:Cancel()
			end
		end)
		nodeScope.add(nodeButton.MouseEnter:Connect(function()
			hovering = true
			show(node)
			move(1.05)
		end))
		nodeScope.add(nodeButton.MouseLeave:Connect(function()
			hovering = false
			if focused == node then
				show(nil)
			end
			move(1)
		end))
		nodeScope.add(nodeButton.SelectionGained:Connect(function()
			show(node)
		end))
		nodeScope.add(nodeButton.SelectionLost:Connect(function()
			if focused == node then
				show(nil)
			end
		end))
		nodeScope.add(nodeButton.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
			then
				startedAt, pressedInput = os.clock(), input
				show(node)
				move(0.92)
			end
		end))
		nodeScope.add(nodeButton.InputEnded:Connect(function(input)
			if pressedInput == input then
				move(if hovering then 1.05 else 1)
			end
		end))
		nodeScope.add(nodeButton.Activated:Connect(function(input)
			local now = os.clock()
			local held = pressedInput == input and startedAt ~= nil and now - startedAt >= HOLD
			startedAt, pressedInput = nil, nil
			move(if hovering then 1.05 else 1)
			if not camera.isTap(input) then
				return
			end
			selected = node
			show(node)
			camera.focus(node.position)
			local state = latest
			if not state or now < requestAt or not inRange(def.tree, lastRow) then
				return
			end
			local max = held
				or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
				or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
			local amount: Types.UpgradeBuyAmount = if max then "max" else "one"
			if TreePurchase.plan(state.data, def, amount) == 0 then
				return
			end
			requestAt = now + 0.18
			Button.playClick()
			remote:FireServer(def.id, amount)
		end))
	end

	return function(state)
		latest = state
		for _, branch in branches do
			branch.line.BackgroundTransparency = if (state.data.trees[branch.parent] or 0) > 0
				then 0.28
				else 0.70
		end
		for _, node in nodes do
			local level = state.data.trees[node.def.id] or 0
			local locked = select(2, status(state, node.def, zone, nodes))
			if level ~= node.level or locked ~= node.locked then
				paint(node, level, locked)
			end
		end
		setTooltip(state, focused or selected)
	end,
		camera
end

return Graph
