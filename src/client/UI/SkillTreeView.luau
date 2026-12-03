--!strict
-- Refs 12–13 and capture-08, measured at 1920×1080:
-- Edge-to-edge opaque overlay. Top/right RGB(16,16,16), top/left
-- RGB(19,11,24), bottom/left RGB(23,0,28); gradient stops 0/.53/1 at 151°.
-- Very faint repeating hex outlines, no corner radius. Header centered at
-- y=42, ~224×36, white-to-lilac text with 2 px charcoal stroke. Divider
-- ~454×10 at y=83, RGB(47,34,60), with a 2 px line and diamond caps.
-- "You have" line centered y≈116, ~20–23 px white with colored currency.
-- Galaxy picker fits the gap above the first node at y≈225. EXIT is
-- ~226×61 at x=8, y=1000, with 2 px wine rim and ~3 px corners.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local UserInputService = game:GetService("UserInputService")
local Config = require(Shared.Config)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local StateController = require(script.Parent.Parent.Controllers.StateController)

local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Milestone = require(script.Parent.Milestone)
local Scope = require(script.Parent.Scope)
local Graph = require(script.Parent.SkillTreeGraph)
local Portals = require(script.Parent.SkillTreePortals)
local Theme = require(script.Parent.Theme)
local Budget = require(script.Parent.WorldGuiBudget)

local SkillTreeView = { onClosed = Signal.new() :: Signal.Signal<> }
type Snapshot = Types.ClientState
type Tree = {
	label: string,
	zone: Types.ZoneDef,
	currency: Types.CurrencyDef,
	nodes: { Types.TreeNodeDef },
}
type Host = {
	open: (string?, Instance?) -> boolean,
	close: () -> (),
	isOpen: () -> boolean,
}
local host: Host? = nil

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

local function backdrop(screen: ScreenGui): Frame
	local fill = Gui.frame(screen, "SkillTreeBackdrop", scale(1, 1))
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Active = true
	fill.ClipsDescendants = true
	local shade = Gui.gradient(fill, rgb(16, 16, 16), rgb(23, 0, 28), 151)
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(16, 16, 16)),
		ColorSequenceKeypoint.new(0.53, rgb(19, 11, 24)),
		ColorSequenceKeypoint.new(1, rgb(23, 0, 28)),
	})

	-- The outlines share a label per row, so the texture costs 24 instances.
	local pattern = string.rep("⬡  ", 47)
	for row = 0, 23 do
		local line = Instance.new("TextLabel")
		line.Name = "HexPattern"
		line.BackgroundTransparency = 1
		line.Font = Enum.Font.Gotham
		line.Text = pattern
		line.TextColor3 = rgb(86, 61, 104)
		line.TextTransparency = 0.955
		line.TextXAlignment = Enum.TextXAlignment.Center
		line.TextScaled = true
		line.Size = scale(1.08, 0.05)
		line.Position = scale(if row % 2 == 0 then -0.04 else -0.029, (row - 1) / 22)
		line.Parent = fill
	end
	return fill
end

local function balanceLine(parent: Frame): (Tree, Snapshot, boolean) -> ()
	local row = Gui.frame(parent, "Balance", scale(0.65, 0.038), scale(0.5, 0.103))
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
	local fill = backdrop(screen)
	-- Keep the 1080p staging area inside the safe viewport on landscape phones.
	local root = Gui.frame(fill, "SkillTree", scale(0.986, 0.981), scale(0.5, 0.5))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.aspect(root, 16 / 9)
	Kit.text(root, "SKILL TREE", {
		size = scale(0.4, 0.051),
		position = scale(0.3, 0.011),
		textSize = 37,
		colors = { rgb(255, 252, 255), rgb(224, 197, 236) },
		stroke = 2,
	})
	Kit.divider(root, {
		width = UDim.new(0.239, 0),
		position = scale(0.5, 0.079),
		color = rgb(47, 34, 60),
	})
	local setBalance = balanceLine(root)

	local picker = Gui.frame(root, "Islands", scale(0.666, 0.035), scale(0.167, 0.139))
	local hint = Kit.text(root, "", {
		size = scale(0.67, 0.031),
		position = scale(0.165, 0.18),
		colors = { rgb(250, 224, 176), rgb(221, 148, 154) },
		textSize = 20,
	})
	hint.FontFace = Kit.font("Bold")
	local field = Gui.frame(root, "Nodes", scale(0.96, 0.704), scale(0.02, 0.218))

	local exit = Kit.tab(root, { label = "EXIT", color = rgb(167, 47, 59), onClick = close })
	exit.Name = "Exit"
	exit.Size = scale(0.118, 0.051)
	exit.Position = scale(0.003, 0.988)
	exit.AnchorPoint = Vector2.new(0, 1)
	Gui.aspect(exit, 226 / 56)

	local current = state
	local mounted: string? = nil
	local graph: ((Snapshot) -> ())? = nil
	local highlights: { [string]: UIStroke } = {}
	local marks: { [string]: TextLabel } = {}
	local function render(snapshot: Snapshot, selected: string?)
		current = snapshot
		local id = selected or mounted or initial
		local tree = trees[id]
		local changed = id ~= mounted
		if changed then
			mounted = id
			field:ClearAllChildren()
			graph = Graph.mount(field, tree.nodes, tree.zone)
		end
		for _, treeId in treeIds do
			local unlocked = snapshot.data.zones[trees[treeId].zone.id] == true
			marks[treeId].Visible = not unlocked
			highlights[treeId].Transparency = if treeId == id then 0.12 else 1
		end
		local zoneLocked = not snapshot.data.zones[tree.zone.id]
		hint.Visible = zoneLocked
		field.Position = scale(0.02, if zoneLocked then 0.218 else 0.178)
		if zoneLocked then
			local _, progress = Milestone.read(snapshot.data, tree.zone.requirement)
			hint.Text = Milestone.label(tree.zone.requirement) .. " · " .. progress
		end
		setBalance(tree, snapshot, changed)
		if graph then
			graph(snapshot)
		end
	end

	for index, treeId in treeIds do
		local tree = trees[treeId]
		local tab = Kit.tab(picker, {
			label = tree.label,
			color = rgb(107, 56, 140),
			onClick = function()
				render(current, treeId)
			end,
		})
		tab.Size = scale(0.135, 1)
		tab.Position = scale((index - 1) / #treeIds + 0.004, 0)
		highlights[treeId] = Gui.stroke(tab, rgb(247, 226, 255), 1.3, 1)
		marks[treeId] = Kit.text(tab, "◆", {
			size = scale(0.10, 0.36),
			position = scale(0.89, 0.035),
			colors = { rgb(255, 220, 151), rgb(190, 113, 75) },
			textSize = 11,
			stroke = 1,
		})
	end

	if not state.data.settings.reducedEffects then
		local zoom = Gui.scale(root)
		zoom.Scale = 0.9
		local pop = Theme.tween(zoom, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 })
		local scope = Scope.new(root)
		scope.onDestroy(function()
			pop:Cancel()
		end)
	end
	render(state, initial)
	return fill, render
end

-- MenuController starts this once so the portal can open the overlay on arrival.
-- The optional callback closes any active dock window before a portal opens it.
function SkillTreeView.start(playerGui: PlayerGui, beforeOpen: (() -> ())?)
	if host then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "EssenceSkillTree"
	screen.DisplayOrder = 60
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false
	screen.Parent = playerGui

	local player = Players.LocalPlayer
	local scope = Scope.new(screen)
	local overlay: Frame? = nil
	local marker: Frame? = nil
	local render: ((Snapshot, string?) -> ())? = nil

	local function close()
		if overlay then
			overlay:Destroy()
			overlay, render = nil, nil
			if marker then
				local old = marker
				marker = nil
				old:Destroy()
			end
			screen.Enabled = false
			Budget.fit(playerGui, player)
			SkillTreeView.onClosed:Fire()
		end
	end

	local function open(treeId: string?, container: Instance?): boolean
		local state = StateController.get()
		if not state or (treeId and not trees[treeId]) then
			return false
		end
		if container and (not marker or marker.Parent ~= container) then
			local previous = marker
			local current = Gui.frame(container, "TreeOverlay", scale(0, 0))
			marker = current
			if previous then
				previous:Destroy()
			end
			current.Destroying:Once(function()
				if marker == current then
					marker = nil
					close()
				end
			end)
		end
		if render then
			render(state, treeId)
			return true
		end
		if beforeOpen and not container then
			beforeOpen()
		end
		overlay, render = build(screen, state, treeId or "galaxy", close)
		screen.Enabled = true
		Budget.fit(playerGui, player)
		return true
	end

	host = {
		open = open,
		close = close,
		isOpen = function()
			return overlay ~= nil
		end,
	}
	scope.onDestroy(function()
		host = nil
	end)
	scope.state(function(state)
		if render then
			render(state)
		end
	end)
	scope.add(UserInputService.InputBegan:Connect(function(input, processed)
		if
			not processed
			and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB)
		then
			close()
		end
	end))
	Portals.start(screen, treeIds, open)
end

function SkillTreeView.open(parent: Instance)
	local playerGui = if parent:IsA("PlayerGui")
		then parent
		else parent:FindFirstAncestorWhichIsA("PlayerGui")
	if playerGui then
		SkillTreeView.start(playerGui)
	end
	local active = host
	if active then
		active.open(nil, parent)
	end
end

function SkillTreeView.close()
	local active = host
	if active then
		active.close()
	end
end

function SkillTreeView.isOpen(): boolean
	local active = host
	return active ~= nil and active.isOpen()
end

return SkillTreeView
