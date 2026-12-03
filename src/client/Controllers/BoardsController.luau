--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.Shared
local Types = require(Shared.Types)
local RunService = game:GetService("RunService")
local Config = require(Shared.Config)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Icons = require(UI.Icons)
local Scope = require(UI.Scope)
local UpgradeBoards = require(UI.UpgradeBoards)
local UpgradeView = require(UI.UpgradeView)
local RunesView = require(UI.RunesView)
local TitlesView = require(UI.TitlesView)
local PrestigeView = require(UI.PrestigeView)
local RollSession = require(UI.RollSession)
local Gui = require(UI.Components.Gui)
local Button = require(UI.Components.Button)
local Panel = require(UI.Components.Panel)
local ProgressBar = require(UI.Components.ProgressBar)
local GalaxyView = require(UI.GalaxyView)
local VoidFeedView = require(UI.VoidFeedView)
local Navigation = require(UI.Navigation)
local Milestone = require(UI.Milestone)
local WorldContext = require(UI.WorldContext)
local WorldTrim = require(UI.WorldTrim)

type Render = (Types.ClientState) -> ()
type BoardSpec = { name: string, accent: Color3, build: (Frame) -> Render, zone: Types.ZoneId? }
type Mounted = {
	surface: SurfaceGui,
	anchor: BasePart,
	originalQuery: boolean,
	originalTransparency: number,
	setMotion: ((boolean) -> ())?,
}

local Boards = {}
local specs: { [string]: BoardSpec } = {
	Galaxy = {
		name = "GALAXY CORE",
		accent = Theme.zones.starfall_isle.accent,
		zone = "starfall_isle",
		build = GalaxyView.new,
	},
	VoidFeed = {
		name = "VOID FEED",
		accent = Theme.zones.void_singularity.accent,
		zone = "void_singularity",
		build = VoidFeedView.new,
	},
	Classes = {
		name = "AURA CLASSES",
		accent = Theme.rare,
		build = function(body)
			Icons.new(
				body,
				"classes",
				UDim2.fromScale(0.21, 0.48),
				UDim2.fromScale(0.395, 0.005),
				Theme.rare
			)
			Gui.text(
				body,
				"Change your aura style and gain a passive bonus.",
				UDim2.fromScale(0.90, 0.16),
				UDim2.fromScale(0.05, 0.46),
				26
			)
			Button.new(
				body,
				"VIEW CLASSES",
				UDim2.fromScale(0.54, 0.26),
				UDim2.fromScale(0.23, 0.68),
				Theme.rare,
				function()
					Navigation.open:Fire("classes")
				end,
				28
			)
			return function() end
		end,
	},
	Ascend = {
		name = "ASCENSION",
		accent = Theme.currencies.shards.color,
		build = function(body)
			return PrestigeView.new(body, false)
		end,
	},
	Transcend = {
		name = "TRANSCENDENCE",
		accent = Theme.currencies.aether.color,
		zone = "rift",
		build = function(body)
			return PrestigeView.new(body, true)
		end,
	},
	Titles = {
		name = "TITLE SHRINE",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
		build = function(body)
			return TitlesView.new(body, true)
		end,
	},
	RuneIndex = {
		name = "RUNE INDEX",
		accent = Theme.zones.rune_sanctum.accent,
		zone = "rune_sanctum",
		build = function(body)
			return RunesView.new(body, 3)
		end,
	},
}

local function lockedText(board: UpgradeBoards.Board): string
	if board.id == "ascension" then
		return "ASCEND TO UNLOCK"
	end
	if board.id == "transcend" then
		return "TRANSCEND TO UNLOCK"
	end
	if board.zone then
		return "UNLOCK " .. string.upper(Theme.zones[board.zone].name)
	end
	return "LOCKED"
end

for _, board in UpgradeBoards.list do
	local accent = UpgradeBoards.accent(board)
	specs[board.anchor] = {
		name = string.upper(board.name),
		accent = accent,
		build = function(body)
			local cards = Gui.frame(body, "Cards", UDim2.fromScale(1, 1))
			cards.Visible = false
			local draw = UpgradeView.new(cards, board.id, true)
			local locked = Gui.text(
				body,
				lockedText(board),
				UDim2.fromScale(0.88, 0.4),
				UDim2.fromScale(0.06, 0.29),
				58,
				true
			)
			locked.TextColor3 = Theme.readable(accent)
			return function(state)
				local enabled = UpgradeBoards.unlocked(board, state)
				cards.Visible = enabled
				locked.Visible = not enabled
				if enabled then
					draw(state)
				end
			end
		end,
	}
end

local function mount(playerGui: PlayerGui, label: string, anchor: BasePart): Mounted
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Essence_" .. label
	surface.ResetOnSpawn = false
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.Face = Enum.NormalId.Front
	surface.Adornee = anchor
	surface.Active = true
	surface.AlwaysOnTop = false
	surface.LightInfluence = 0
	surface.Brightness = 1.65
	surface.MaxDistance = 300 -- measured from the character; spawn is ~100 studs from the boards
	surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local originalQuery = anchor.CanQuery
	-- The world contract allows invisible non-query anchors, but SurfaceGui input needs a queryable face.
	anchor.CanQuery = true
	surface.Parent = playerGui
	return {
		surface = surface,
		anchor = anchor,
		originalQuery = originalQuery,
		originalTransparency = anchor.LocalTransparencyModifier,
	}
end

local function createBoard(mounted: Mounted, spec: BoardSpec)
	local panel = Panel.new(
		mounted.surface,
		UDim2.fromScale(0.984, 0.98),
		UDim2.fromScale(0.008, 0.005),
		spec.name,
		spec.accent,
		nil,
		true
	)
	mounted.setMotion = WorldTrim.mount(panel.root, spec.accent)
	local display = Gui.frame(panel.body, "Display", UDim2.fromScale(1, 1))
	local draw = spec.build(display)
	local zone = spec.zone
	local locked = if zone
		then Gui.text(
			panel.body,
			"UNLOCK " .. string.upper(Theme.zones[zone].name),
			UDim2.fromScale(0.9, 0.4),
			UDim2.fromScale(0.05, 0.27),
			43,
			true
		)
		else nil
	if locked then
		locked.TextColor3 = Theme.readable(spec.accent)
		display.Visible = false
	end
	Scope.new(mounted.surface).state(function(state)
		local unlocked = not zone or state.data.zones[zone] == true
		display.Visible = unlocked
		if locked then
			locked.Visible = not unlocked
		end
		if unlocked then
			draw(state)
		end
	end)
end

local function createGate(mounted: Mounted, zone: Types.ZoneDef)
	local surface = mounted.surface
	local plaque = Gui.tintedSlab(
		surface,
		"Milestone",
		UDim2.fromScale(0.968, 0.94),
		UDim2.fromScale(0.016, 0.025),
		zone.accent,
		false
	)
	surface.Active = false
	mounted.anchor.CanQuery = mounted.originalQuery
	mounted.setMotion = WorldTrim.mount(plaque, zone.accent)
	local heading = Gui.left(
		Gui.text(
			plaque,
			zone.name,
			UDim2.fromScale(0.76, 0.24),
			UDim2.fromScale(0.055, 0.065),
			52,
			true
		)
	)
	heading.TextColor3 = Theme.readable(zone.accent)
	Icons.new(
		plaque,
		"locked",
		UDim2.fromScale(0.12, 0.24),
		UDim2.fromScale(0.825, 0.065),
		zone.accent
	)
	Gui.left(
		Gui.text(
			plaque,
			zone.description,
			UDim2.fromScale(0.89, 0.22),
			UDim2.fromScale(0.055, 0.30),
			24
		)
	)
	local requirement = Gui.left(
		Gui.text(
			plaque,
			zone.requirement.label,
			UDim2.fromScale(0.89, 0.18),
			UDim2.fromScale(0.055, 0.54),
			25,
			true
		)
	)
	requirement.TextColor3 = Theme.readable(zone.accent)
	local progress =
		ProgressBar.new(plaque, UDim2.fromScale(0.89, 0.17), UDim2.fromScale(0.055, 0.75))
	surface.Enabled = false
	Scope.new(surface).state(function(state)
		local unlocked = state.data.zones[zone.id] == true
		surface.Enabled = not unlocked
		mounted.anchor.LocalTransparencyModifier = if unlocked
			then 1
			else mounted.originalTransparency
		if not unlocked then
			local fraction, text = Milestone.read(state.data, zone.requirement)
			progress.label.Text = text
			progress.set(
				fraction,
				zone.accent,
				Theme.readable(zone.accent),
				state.data.settings.reducedEffects
			)
		end
	end)
end

local function detach(mounted: Mounted)
	if mounted.anchor.Parent then
		mounted.anchor.CanQuery = mounted.originalQuery
		mounted.anchor.LocalTransparencyModifier = mounted.originalTransparency
	end
	mounted.surface:Destroy()
end

function Boards.init() end

function Boards.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local scope = Scope.new(playerGui)
	local surfaces: { [string]: Mounted } = {}
	local world: Instance? = nil
	local worldAdded: RBXScriptConnection? = nil
	local worldRemoving: RBXScriptConnection? = nil
	local queued = false
	local alive = true

	local function reconcile()
		queued = false
		if not alive then
			return
		end
		local active = world
		local folder = if active then active:FindFirstChild("Boards") else nil
		local gates = if active then active:FindFirstChild("Gates") else nil

		local function update(id: string, target: Instance?, build: (Mounted) -> ())
			local mounted = surfaces[id]
			if mounted and mounted.anchor ~= target then
				detach(mounted)
				surfaces[id] = nil
			end
			if not surfaces[id] and target and target:IsA("BasePart") then
				local view = mount(playerGui, id, target)
				surfaces[id] = view
				build(view)
			end
		end

		for id, spec in specs do
			update(id, if folder then folder:FindFirstChild(id) else nil, function(view)
				createBoard(view, spec)
			end)
		end
		for _, zone in Config.Zones do
			if zone.requirement.kind ~= "free" then
				local model = if gates then gates:FindFirstChild(zone.id) else nil
				update(zone.id, if model then model:FindFirstChild("Sign") else nil, function(view)
					createGate(view, zone)
				end)
			end
		end
	end

	local function queue(instance: Instance?)
		if queued or not alive then
			return
		end
		if
			instance
			and instance.Name ~= "Boards"
			and instance.Name ~= "Gates"
			and instance.Name ~= "Sign"
			and not specs[instance.Name]
			and not Theme.zones[instance.Name]
		then
			return
		end
		queued = true
		task.defer(reconcile)
	end

	local function bind()
		local found = Workspace:FindFirstChild("World")
		if found == world then
			return
		end
		if worldAdded then
			worldAdded:Disconnect()
		end
		if worldRemoving then
			worldRemoving:Disconnect()
		end
		world = found
		if found then
			worldAdded = found.DescendantAdded:Connect(queue)
			worldRemoving = found.DescendantRemoving:Connect(queue)
		end
		queue(nil)
	end

	scope.add(Workspace.ChildAdded:Connect(function(child)
		if child.Name == "World" then
			bind()
		end
	end))
	scope.add(Workspace.ChildRemoved:Connect(function(child)
		if child == world then
			bind()
		end
	end))
	scope.onDestroy(function()
		alive = false
		if worldAdded then
			worldAdded:Disconnect()
		end
		if worldRemoving then
			worldRemoving:Disconnect()
		end
		for _, view in surfaces do
			detach(view)
		end
		table.clear(surfaces)
	end)
	local elapsed = 0
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 0.27 then
			return
		end
		elapsed = 0
		local position = WorldContext.position(Players.LocalPlayer)
		local animate = not Theme.reduced()
		for _, view in surfaces do
			if view.setMotion then
				view.setMotion(
					animate
						and view.surface.Enabled
						and position ~= nil
						and (position - view.anchor.Position).Magnitude < 120
				)
			end
		end
	end))
	bind()
	RollSession.start(playerGui)
end

return Boards
