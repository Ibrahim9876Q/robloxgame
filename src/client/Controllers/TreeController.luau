--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local StateController = require(script.Parent.StateController)
local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Scope = require(UI.Scope)
local Gui = require(UI.Components.Gui)
local Button = require(UI.Components.Button)
local TreeTile = require(UI.TreeTile)
local TreeLinks = require(UI.TreeLinks)
local TreeTooltip = require(UI.TreeTooltip)
local WorldContext = require(UI.WorldContext)

local Tree = {}
local HOLD_SECONDS = 0.46
local REACH = 10
local DETAIL_RANGE = 12
local VIEW_RANGE = 145
local MOTION_RANGE = 82
local spacing, size = Config.Space.TREE_TILE_SPACING, Config.Space.TREE_TILE_SIZE

local zones: { [Types.TreeId]: Types.ZoneId } = {
	galaxy = "starfall_isle",
	lunar = "lunar_crater",
	nebula = "nebula_drift",
	comet = "comet_reach",
	solar = "solar_array",
	void = "void_singularity",
	constellation = "constellation_peak",
}
local definitions: { [string]: { Types.TreeNodeDef } } = {}
for _, def in Config.Trees do
	local list = definitions[def.tree] or {}
	table.insert(list, def)
	definitions[def.tree] = list
end

type Node = {
	def: Types.TreeNodeDef,
	tile: TreeTile.Tile,
	prompt: ProximityPrompt,
	part: BasePart,
	view: TreeTooltip.View?,
	confirmedLevel: number,
	confirmedUntil: number,
}
type Branch = { parent: Node, child: Node, link: TreeLinks.Link }
type Court = {
	anchor: BasePart,
	folder: Folder,
	zone: Types.ZoneId,
	accent: Color3,
	nodes: { [string]: Node },
	branches: { Branch },
	rendered: Types.ClientState?,
}

local function makeSlab(court: Court, def: Types.TreeNodeDef): Part
	local anchor = court.anchor
	local offset = Vector3.new(def.grid.X * spacing.X, anchor.Size.Y * 0.5, -def.grid.Y * spacing.Y)
	local center = anchor.CFrame:PointToWorldSpace(offset)
	local part = Instance.new("Part")
	part.Name = def.id
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.LocalTransparencyModifier = 1
	part.CastShadow = false
	part.Material = Enum.Material.Slate
	part.Color = Theme.ink
	part.Size = Vector3.new(size.X, size.Y, 0.30)
	-- The front face points up and the top of its artwork points away from the entrance.
	part.CFrame = CFrame.lookAt(
		center + anchor.CFrame.UpVector * 0.15,
		center + anchor.CFrame.UpVector,
		anchor.CFrame.LookVector
	)
	part.Parent = court.folder
	return part
end

local function makeNode(
	court: Court,
	playerGui: PlayerGui,
	def: Types.TreeNodeDef,
	remote: RemoteEvent
): Node
	local part = makeSlab(court, def)
	local tile = TreeTile.mount(playerGui, part, def, court.accent)

	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, 0, -1.05)
	attachment.Parent = part
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyUpgrade"
	prompt.ObjectText = def.name
	prompt.ActionText = "Buy"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.ClickablePrompt = true
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = REACH
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Enabled = false
	prompt.Parent = attachment

	local node: Node = {
		def = def,
		tile = tile,
		prompt = prompt,
		part = part,
		view = nil,
		confirmedLevel = 0,
		confirmedUntil = 0,
	}
	local scope = Scope.new(part)
	local nextRequest = 0
	local function purchase(started: number)
		local view = node.view
		local position = WorldContext.position(Players.LocalPlayer)
		local now = os.clock()
		if
			not view
			or not view.state.buyable
			or not position
			or (position - attachment.WorldPosition).Magnitude > REACH
			or now < nextRequest
		then
			return
		end
		nextRequest = now + 0.18
		local max = now - started >= HOLD_SECONDS
			or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		tile.pop(false, Theme.reduced())
		Button.playClick()
		remote:FireServer(def.id, if max then "max" else "one")
	end

	local clickStarted: number? = nil
	scope.add(tile.input.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			clickStarted = os.clock()
		end
	end))
	scope.add(tile.input.Activated:Connect(function()
		purchase(clickStarted or os.clock())
		clickStarted = nil
	end))

	local promptStarted: number? = nil
	scope.add(prompt.Triggered:Connect(function(player)
		if player == Players.LocalPlayer then
			promptStarted = os.clock()
		end
	end))
	scope.add(prompt.TriggerEnded:Connect(function(player)
		if player == Players.LocalPlayer and promptStarted then
			purchase(promptStarted)
			promptStarted = nil
		end
	end))
	scope.add(prompt.PromptHidden:Connect(function()
		promptStarted = nil
	end))
	scope.onDestroy(function()
		tile.surface:Destroy()
	end)
	return node
end

local function mount(
	courts: Folder,
	playerGui: PlayerGui,
	anchor: BasePart,
	zone: Types.ZoneId,
	remote: RemoteEvent
): Court
	local folder = Instance.new("Folder")
	folder.Name = anchor.Name
	folder.Parent = courts
	local court: Court = {
		anchor = anchor,
		folder = folder,
		zone = zone,
		accent = Theme.zones[zone].accent,
		nodes = {},
		branches = {},
		rendered = nil,
	}
	local nodes = definitions[anchor.Name]
	if nodes then
		for _, def in nodes do
			court.nodes[def.id] = makeNode(court, playerGui, def, remote)
		end
	end
	local phase = 0
	for _, node in court.nodes do
		for _, parentId in node.def.requires do
			local parent = court.nodes[parentId]
			if parent then
				local shift = anchor.CFrame.UpVector * 0.07
				local link = TreeLinks.new(
					folder,
					parent.part.Position + shift,
					node.part.Position + shift,
					court.accent,
					phase
				)
				table.insert(court.branches, { parent = parent, child = node, link = link })
				phase = (phase + 0.12) % 0.84
			end
		end
	end
	return court
end

local function renderCourt(
	court: Court,
	state: Types.ClientState,
	position: Vector3?
): (Node?, number)
	-- Include the full depth of the court when the player is near the anchor's far end.
	local near = position ~= nil
		and (position - court.anchor.Position).Magnitude <= VIEW_RANGE + court.anchor.Size.Z
	local motion = not state.data.settings.reducedEffects
	local redraw = near and court.rendered ~= state
	local closest: Node? = nil
	local nearestDistance = DETAIL_RANGE
	for _, node in court.nodes do
		local distance = if near and position
			then (position - node.part.Position).Magnitude
			else math.huge
		local visible = distance < VIEW_RANGE
		local animate = motion and distance < MOTION_RANGE
		if redraw then
			local view = TreeTile.read(node.def, state.data, court.zone)
			node.view = { def = node.def, state = view, accent = court.accent }
			node.tile.render(view, state.stats.essenceTier, animate)
		else
			node.tile.animate(animate)
		end
		node.tile.surface.Enabled = visible
		node.part.LocalTransparencyModifier = if visible then 0 else 1
		node.part.CanQuery = visible
		local view = node.view
		node.prompt.Enabled = visible and view ~= nil and view.state.buyable
		if view and distance < nearestDistance then
			closest, nearestDistance = node, distance
		end
	end
	court.rendered = if near then state else nil

	for _, branch in court.branches do
		local parent = branch.parent
		local child = branch.child
		local distance = if near and position
			then (position - parent.part.Position:Lerp(child.part.Position, 0.5)).Magnitude
			else math.huge
		branch.link.render(
			(state.data.trees[parent.def.id] or 0) > 0,
			distance < VIEW_RANGE,
			motion and distance < MOTION_RANGE
		)
	end
	return closest, nearestDistance
end

function Tree.init() end

function Tree.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceTreeDetails", 13)
	local tooltip = TreeTooltip.mount(root)
	local scope = Scope.new(screen)
	local rendered = Instance.new("Folder")
	rendered.Name = "LocalTreeTiles"
	rendered.Parent = Workspace
	local courts: { [string]: Court? } = {}
	local remote = Net.event("BuyTreeNode")

	scope.onDestroy(function()
		rendered:Destroy()
	end)
	scope.add(
		Net.event("TreeNodeBought").OnClientEvent
			:Connect(function(payload: { id: string, newLevel: number, levels: number })
				for _, court in courts do
					local node = if court then court.nodes[payload.id] else nil
					if node then
						node.confirmedLevel = payload.newLevel
						node.confirmedUntil = os.clock() + 1.35
						node.tile.pop(true, Theme.reduced())
						break
					end
				end
			end)
	)

	local elapsed = 0.18
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 0.18 then
			return
		end
		elapsed = 0
		local state = StateController.get()
		local folder = WorldContext.folder("Trees")
		local position = WorldContext.position(player)
		local closest: Node? = nil
		local nearestDistance = DETAIL_RANGE
		for treeId, zoneId in zones do
			local zone: Types.ZoneId = zoneId :: Types.ZoneId
			local candidate = if folder then folder:FindFirstChild(treeId) else nil
			local court: Court? = courts[treeId]
			if court and court.anchor ~= candidate then
				court.folder:Destroy()
				courts[treeId] = nil
				court = nil
			end
			if not court and candidate and candidate:IsA("BasePart") then
				court = mount(rendered, playerGui, candidate, zone, remote)
				courts[treeId] = court
			end
			if court and state then
				local node, distance = renderCourt(court, state, position)
				if node and distance < nearestDistance then
					closest, nearestDistance = node, distance
				end
			end
		end
		if closest and state then
			local confirmation = if os.clock() < closest.confirmedUntil
				then string.format("PURCHASED · LEVEL %d", closest.confirmedLevel)
				else nil
			tooltip(
				closest.view,
				state.stats.essenceTier,
				state.data.settings.reducedEffects,
				confirmation
			)
		else
			tooltip(nil, 1, true)
		end
	end))
end

return Tree
