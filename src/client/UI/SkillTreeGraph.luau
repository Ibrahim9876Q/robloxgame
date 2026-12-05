--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local AscensionTree = require(Shared.Config.AscensionTree)
local BigNum = require(Shared.Util.BigNum)
local FloorAccess = require(Shared.FloorAccess)
local Net = require(Shared.Net)
local TreePurchase = require(Shared.TreePurchase)
local Types = require(Shared.Types)

local Artwork = require(script.Parent.SkillTreeArtwork)
local Camera = require(script.Parent.SkillTreeCamera)
local Details = require(script.Parent.SkillTreeDetails)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Scope = require(script.Parent.Scope)

local Graph = {}
type Snapshot = Types.ClientState
type Amount = number | Types.BigNum
type NodeDef = AscensionTree.Node
type Owned = { [string]: true }
type Node = {
	def: NodeDef,
	position: Vector2,
	color: Color3,
	price: Types.BigNum,
	costText: string,
	effectText: string,
}
type Branch = { line: Frame, parent: string }

local NODE_SIZE = Vector2.new(170, 112)
local GRID_STEP = Vector2.new(208, 152)
local MARGIN = NODE_SIZE / 2 + Vector2.new(20, 20)
local INK = Color3.fromRGB(16, 10, 24)
local LOCKED = Color3.fromRGB(174, 155, 192)
local OWNED = Color3.fromRGB(250, 214, 131)
local SCALE = UDim2.fromScale
local OFFSET = UDim2.fromOffset
local riftAscensions = assert(FloorAccess.zone("rift")).requirement.amount
local thirdFloor = FloorAccess.entry(3)

local function amount(value: Amount): Types.BigNum
	return if typeof(value) == "number" then BigNum.new(value) else value
end

local function effectText(effect: typeof(AscensionTree.nodes[1].effect)): string
	if effect.kind == "autoFarm" then
		local rate = effect.perSecond
		local display = if rate < 1 then tostring(rate) else BigNum.format(BigNum.new(rate))
		return "+" .. display .. " " .. Details.currencyName(effect.currency) .. "/s"
	end
	local name = string.gsub(effect.board, "(%l)(%u)", "%1 %2")
	name = string.gsub(name, "[_%-]", " ")
	name = string.gsub(name, "%f[%a]%l", string.upper)
	return "Keep " .. name .. (if string.match(name, " Upgrades$") then "" else " Upgrades")
end

function Graph.ascensions(data: Types.PlayerData): number
	local counters = data.counters
	local lifetime = (counters.ascensionsLifetime or 0)
		+ math.max(0, data.ascensions - (counters.ascensionsTracked or 0))
	return math.max(
		data.ascensions,
		lifetime,
		if data.transcendences > 0 then riftAscensions else 0
	)
end

local function requirement(def: NodeDef, ascensions: number, data: Types.PlayerData): string?
	if TreePurchase.ascensionNodeUnlocked(data, def) then
		return nil
	end
	if ascensions < def.requiresAscensions then
		return string.format("Requires %d Ascensions", def.requiresAscensions)
	end
	local floorGate = if thirdFloor then thirdFloor.requirement else nil
	if
		floorGate
		and floorGate.kind == "transcendences"
		and def.requiresAscensions >= riftAscensions
		and data.transcendences < floorGate.amount
	then
		return string.format(
			"Requires %d %s",
			floorGate.amount,
			if floorGate.amount == 1 then "Transcendence" else "Transcendences"
		)
	end
	local missing: { string } = {}
	for _, id in def.parents do
		if not data.ascensionTree[id] then
			local parent = AscensionTree.byId[id]
			table.insert(missing, if parent then parent.name else id)
		end
	end
	return if #missing > 0 then "Requires " .. table.concat(missing, ", ") else "Locked"
end

function Graph.mount(field: Frame, inspector: Frame): ((Snapshot) -> (), Camera.Controls?)
	local first = AscensionTree.nodes[1]
	if not first then
		Kit.text(field, "Ascension Tree unavailable", {
			size = SCALE(0.84, 0.12),
			position = SCALE(0.08, 0.44),
			textSize = 23,
		})
		return function() end, nil
	end

	local low = Vector2.new(first.column, first.row)
	local high = low
	local initial = first
	for _, def in AscensionTree.nodes do
		low = Vector2.new(math.min(low.X, def.column), math.min(low.Y, def.row))
		high = Vector2.new(math.max(high.X, def.column), math.max(high.Y, def.row))
		if def.row < initial.row or (def.row == initial.row and def.column < initial.column) then
			initial = def
		end
	end
	local bounds = (high - low) * GRID_STEP + MARGIN * 2
	local canvas = Gui.frame(field, "AscensionNodes", OFFSET(bounds.X, bounds.Y))
	local nodes: { [string]: Node } = {}
	local branches: { Branch } = {}
	for _, def in AscensionTree.nodes do
		local price = amount(def.cost.amount)
		local currency: Types.CurrencyId = def.cost.currency
		nodes[def.id] = {
			def = def,
			position = (Vector2.new(def.column, def.row) - low) * GRID_STEP + MARGIN,
			color = Details.currencyColor(currency),
			price = price,
			costText = BigNum.format(price) .. " " .. Details.currencyName(currency),
			effectText = effectText(def.effect),
		}
	end

	local selected = nodes[initial.id]
	local camera = Camera.mount(field, canvas, bounds, {
		initialFocus = selected.position,
		readableScale = 0.68,
	})
	for _, def in AscensionTree.nodes do
		local node = nodes[def.id]
		for _, id in def.parents do
			local parent = nodes[id]
			if parent then
				local delta = node.position - parent.position
				local mid = parent.position:Lerp(node.position, 0.5)
				local line =
					Gui.frame(canvas, "Branch", OFFSET(delta.Magnitude, 3), OFFSET(mid.X, mid.Y))
				line.AnchorPoint = Vector2.new(0.5, 0.5)
				line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				line.BackgroundColor3 = node.color
				table.insert(branches, { line = line, parent = id })
			end
		end
	end

	local latest: Snapshot? = nil
	local owned: Owned = {}
	local ascensions = 0
	local nextRequest = 0
	local remote = Net.event("BuyAscensionNode")
	local renderDetails = Details.mount(inspector, function()
		local state = latest
		local node = selected
		local now = os.clock()
		if
			not state
			or now < nextRequest
			or owned[node.def.id]
			or not TreePurchase.ascensionNodeUnlocked(state.data, node.def)
			or not BigNum.gte(state.data.currencies[node.def.cost.currency], node.price)
		then
			return false
		end
		nextRequest = now + 0.28
		remote:FireServer(node.def.id)
		return true
	end)
	local visuals: { [string]: Artwork.NodeView } = {}
	local function paint(node: Node, data: Types.PlayerData)
		local hasNode = owned[node.def.id] == true
		local gate = if hasNode then nil else requirement(node.def, ascensions, data)
		local status = if hasNode
			then "Owned"
			elseif ascensions < node.def.requiresAscensions then gate or ""
			elseif gate then "Locked"
			else ""
		visuals[node.def.id].render(
			if hasNode then OWNED elseif gate then LOCKED else node.color,
			status,
			hasNode,
			node == selected
		)
	end

	local function inspect()
		local state = latest
		if not state then
			return
		end
		local node = selected
		local balance = state.data.currencies[node.def.cost.currency]
		local hasNode = owned[node.def.id] == true
		local gate = if hasNode then nil else requirement(node.def, ascensions, state.data)
		local affordable = BigNum.gte(balance, node.price)
		renderDetails({
			id = node.def.id,
			name = node.def.name,
			description = node.def.description,
			effect = node.effectText,
			cost = node.costText,
			balance = balance,
			color = if hasNode then OWNED else node.color,
			status = if hasNode
				then ""
				elseif gate then gate
				elseif not affordable then "Need more currency"
				else "",
			canBuy = not hasNode and gate == nil and affordable,
			owned = hasNode,
			reduced = state.data.settings.reducedEffects,
		})
	end

	local function selectNode(node: Node)
		local state = latest
		if not state or selected == node then
			return
		end
		local previous = selected
		selected = node
		paint(previous, state.data)
		paint(node, state.data)
		inspect()
	end

	for _, def in AscensionTree.nodes do
		local node = nodes[def.id]
		local view = Artwork.node(canvas, OFFSET(NODE_SIZE.X, NODE_SIZE.Y), def.id, def.name, INK)
		view.button.Position = OFFSET(node.position.X, node.position.Y)
		visuals[def.id] = view
		local scope = Scope.new(view.button)
		scope.add(view.button.Activated:Connect(function(input)
			if camera.isTap(input) then
				selectNode(node)
				camera.focus(node.position)
			end
		end))
		scope.add(view.button.SelectionGained:Connect(function()
			selectNode(node)
			camera.focus(node.position)
		end))
	end

	return function(state)
		latest = state
		owned = state.data.ascensionTree
		ascensions = Graph.ascensions(state.data)
		for _, branch in branches do
			branch.line.BackgroundTransparency = if owned[branch.parent] then 0.22 else 0.72
		end
		for _, node in nodes do
			paint(node, state.data)
		end
		inspect()
	end,
		camera
end

return Graph
