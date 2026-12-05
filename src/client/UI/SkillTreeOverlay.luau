--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Types = require(Shared.Types)

local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Scope = require(script.Parent.Scope)
local Artwork = require(script.Parent.SkillTreeArtwork)
local Graph = require(script.Parent.SkillTreeGraph)

type Snapshot = Types.ClientState
type Tree = {
	label: string,
	zone: Types.ZoneDef,
	currency: Types.CurrencyDef,
	nodes: { Types.TreeNodeDef },
}

local rgb = Color3.fromRGB
local scale = UDim2.fromScale
local zoneDefs: { [string]: Types.ZoneDef } = {}
local currencyDefs: { [string]: Types.CurrencyDef } = {}
for _, zone in Config.Zones do
	zoneDefs[zone.id] = zone
end
for _, currency in Config.Currencies do
	currencyDefs[currency.id] = currency
end

local treeIds: { string } =
	{ "galaxy", "lunar", "comet", "solar", "nebula", "void", "constellation" }
local trees: { [string]: Tree } = {
	galaxy = {
		label = "GALAXY",
		zone = zoneDefs.starfall_isle,
		currency = currencyDefs.stardust,
		nodes = {},
	},
	lunar = {
		label = "LUNAR",
		zone = zoneDefs.lunar_crater,
		currency = currencyDefs.moonstone,
		nodes = {},
	},
	comet = {
		label = "COMET",
		zone = zoneDefs.comet_reach,
		currency = currencyDefs.cometShards,
		nodes = {},
	},
	solar = {
		label = "SOLAR",
		zone = zoneDefs.solar_array,
		currency = currencyDefs.solarFlux,
		nodes = {},
	},
	nebula = {
		label = "NEBULA",
		zone = zoneDefs.nebula_drift,
		currency = currencyDefs.nebulaGas,
		nodes = {},
	},
	void = {
		label = "VOID",
		zone = zoneDefs.void_singularity,
		currency = currencyDefs.voidMatter,
		nodes = {},
	},
	constellation = {
		label = "CONSTELLATION",
		zone = zoneDefs.constellation_peak,
		currency = currencyDefs.starlight,
		nodes = {},
	},
}
for _, def in Config.Trees do
	table.insert(trees[def.tree].nodes, def)
end

local function balanceLine(parent: Frame): (Tree?, Snapshot, boolean) -> ()
	local row = Gui.frame(parent, "Balance", scale(0.65, 0.038), scale(0.5, 0.075))
	row.AnchorPoint = Vector2.new(0.5, 0)
	local layout = Gui.list(row, 0, true)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local function word(text: string, order: number): TextLabel
		local label =
			Kit.text(row, text, { size = scale(0, 1), position = scale(0, 0), stroke = 1.35 })
		label.AutomaticSize = Enum.AutomaticSize.X
		label.FontFace = Kit.font("Bold")
		label.TextScaled = false
		label.LayoutOrder = order
		return label
	end
	local phrase = word("You have ", 1)
	local amount = word("", 2)
	local currency = word("", 3)
	local scope = Scope.new(row)
	local function sizeText()
		local size = math.max(1, math.round(row.AbsoluteSize.Y * 0.59))
		phrase.TextSize, amount.TextSize, currency.TextSize = size, size, size
		layout.Padding = UDim.new(0, math.max(2, math.round(size * 0.21)))
	end
	scope.add(row:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeText))
	sizeText()
	local count = Counter.bind(amount, BigNum.zero())
	return function(tree, state, immediate)
		row.Visible = tree ~= nil
		if not tree then
			return
		end
		currency.Text = tree.currency.name
		currency.TextColor3 = Kit.colors[tree.currency.id] or tree.currency.color
		count(
			state.data.currencies[tree.currency.id],
			immediate or state.data.settings.reducedEffects
		)
	end
end

local function build(
	screen: ScreenGui,
	state: Snapshot,
	initial: string,
	close: () -> ()
): (Frame, (Snapshot, string?) -> ())
	local fill = Gui.frame(screen, "Content", scale(1, 1))
	local root = Gui.frame(fill, "SkillTree", scale(0.968, 0.974), scale(0.5, 0.5))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	local scope = Scope.new(root)
	Kit.text(root, "SKILL TREE", {
		size = scale(0.7, 0.061),
		position = scale(0.15, 0.002),
		textSize = 39,
		colors = { rgb(255, 252, 255), rgb(224, 197, 236) },
		stroke = 2,
	})
	Kit.divider(root, {
		width = UDim.new(0.25, 0),
		position = scale(0.5, 0.063),
		color = rgb(93, 62, 115),
	})
	local setBalance = balanceLine(root)
	local picker = Gui.frame(root, "Islands", scale(0.88, 0.054), scale(0.5, 0.121))
	picker.AnchorPoint = Vector2.new(0.5, 0)
	local graphPanel = Kit.panel(root, {
		size = scale(0.72, 0.72),
		position = scale(0.01, 0.19),
		border = rgb(72, 48, 91),
		fill = rgb(18, 10, 27),
	})
	graphPanel.BackgroundTransparency = 0.32
	local field = Gui.frame(graphPanel, "Nodes", scale(1, 1))
	local inspector = Gui.frame(root, "Inspector", scale(0.25, 0.33), scale(0.738, 0.19))
	local empty = Kit.text(graphPanel, "Unlock an activity area to see its skill tree.", {
		size = scale(0.90, 0.18),
		position = scale(0.05, 0.41),
		textSize = 27,
	})
	local controls = Gui.frame(root, "ViewControls", scale(0.32, 0.057), scale(0.99, 0.991))
	controls.AnchorPoint = Vector2.new(1, 1)
	Artwork.exit(fill, close)

	local current = state
	local mounted: string? = nil
	local graph: ((Snapshot) -> ())? = nil
	local camera: Graph.Controls? = nil
	local tabs: { [string]: GuiButton } = {}
	local highlights: { [string]: UIStroke } = {}
	local visible: { string } = {}

	local function layout()
		local size = root.AbsoluteSize
		local portrait = size.X < size.Y
		local compact = size.Y < 580
		local columns = math.max(1, math.min(#visible, if portrait then 4 else #treeIds))
		local rows = math.max(1, math.ceil(#visible / columns))
		local pickerHeight = if portrait then 0.044 * rows elseif compact then 0.067 else 0.052
		picker.Size = scale(if portrait then 0.99 else 0.91, pickerHeight)
		local tabWidth = math.min(if portrait then 0.31 else 0.20, 0.98 / columns)
		for index, treeId in visible do
			local n = index - 1
			local row, column = math.floor(n / columns), n % columns
			local rowSize = math.min(columns, #visible - row * columns)
			local tab = tabs[treeId]
			tab.Size = scale(tabWidth * 0.94, 0.91 / rows)
			tab.Position = scale(0.5 - rowSize * tabWidth / 2 + column * tabWidth, row / rows)
		end
		local top = 0.132 + pickerHeight
		graphPanel.Position = scale(0.01, top)
		graphPanel.Size =
			scale(if portrait then 0.98 else 0.71, (if portrait then 0.72 else 0.915) - top)
		inspector.Position =
			scale(if portrait then 0.01 else 0.735, if portrait then 0.732 else top)
		inspector.Size = scale(if portrait then 0.98 else 0.254, if portrait then 0.181 else 0.38)
		controls.Size = scale(
			if portrait then 0.64 elseif compact then 0.34 else 0.26,
			if compact and not portrait then 0.07 else 0.05
		)
	end

	local function render(snapshot: Snapshot, requested: string?)
		current = snapshot
		local changedTabs = false
		table.clear(visible)
		for _, treeId in treeIds do
			local tree = trees[treeId]
			local show = snapshot.data.zones[tree.zone.id] == true
			local tab = tabs[treeId]
			changedTabs = changedTabs or tab.Visible ~= show
			tab.Visible = show
			tab.Selectable = show
			if show then
				table.insert(visible, treeId)
			end
		end
		local preferred = requested or mounted or initial
		local id = if table.find(visible, preferred)
			then preferred
			elseif mounted and table.find(visible, mounted) then mounted
			else visible[1]
		local switched = id ~= mounted
		local tree = if id then trees[id] else nil
		if switched then
			mounted = id
			field:ClearAllChildren()
			inspector:ClearAllChildren()
			graph, camera = nil, nil
			if tree then
				graphPanel.BackgroundColor3 = rgb(15, 11, 26):Lerp(tree.currency.color, 0.17)
				graph, camera = Graph.mount(field, inspector, tree.nodes, tree.zone)
			end
		end
		for _, treeId in treeIds do
			highlights[treeId].Transparency = if treeId == id then 0.05 else 1
		end
		empty.Visible = tree == nil
		controls.Visible = tree ~= nil
		setBalance(tree, snapshot, switched)
		if graph then
			graph(snapshot)
		end
		if changedTabs then
			layout()
		end
	end

	for _, treeId in treeIds do
		local tree = trees[treeId]
		local tab = Kit.tab(picker, {
			label = tree.label,
			color = tree.currency.color:Lerp(rgb(77, 47, 103), 0.48),
			onClick = function()
				render(current, treeId)
			end,
		})
		tab.Visible = false
		tabs[treeId] = tab
		highlights[treeId] = Gui.stroke(tab, rgb(247, 226, 255), 2, 1)
	end
	for index, action in
		{
			{ label = "−", factor = 1 / 1.25 },
			{ label = "FIT", factor = 1 },
			{ label = "+", factor = 1.25 },
		}
	do
		local tab = Kit.tab(controls, {
			label = action.label,
			color = rgb(91, 54, 127),
			onClick = function()
				local active = camera
				if not active then
					return
				end
				if action.factor == 1 then
					active.reset()
				else
					active.zoom(action.factor)
				end
			end,
		})
		tab.Size = scale(0.31, 1)
		tab.Position = scale((index - 1) * 0.345, 0)
	end

	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	render(state, initial)
	layout()
	return fill, render
end

return { build = build, treeIds = treeIds }
