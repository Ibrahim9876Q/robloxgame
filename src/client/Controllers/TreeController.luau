--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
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
local TreeTile = require(UI.TreeTile)
local TreeLinks = require(UI.TreeLinks)
local TreeTooltip = require(UI.TreeTooltip)
local WorldContext = require(UI.WorldContext)
local TreeInput = require(UI.TreeInput)
local Budget = require(UI.WorldGuiBudget)

local Tree = {}
local DETAIL_MARGIN = 0.70
local DETAIL_HEIGHT = 4.5
local DETAIL_CAMERA_RANGE = 36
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
	tile: TreeTile.Tile?,
	prompt: ProximityPrompt?,
	part: BasePart,
	underlight: BasePart,
	view: TreeTooltip.View?,
	confirmedLevel: number,
	confirmedUntil: number,
	retryAt: number,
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

local function detailDistance(
	part: BasePart,
	playerPosition: Vector3,
	cameraPosition: Vector3
): number?
	local offset = part.CFrame:PointToObjectSpace(playerPosition)
	local height = -offset.Z - part.Size.Z * 0.5
	local outsideX = math.max(0, math.abs(offset.X) - part.Size.X * 0.5)
	local outsideY = math.max(0, math.abs(offset.Y) - part.Size.Y * 0.5)
	if
		height < -0.15
		or height > DETAIL_HEIGHT
		or outsideX * outsideX + outsideY * outsideY > DETAIL_MARGIN * DETAIL_MARGIN
		or (cameraPosition - part.Position).Magnitude > DETAIL_CAMERA_RANGE
	then
		return nil
	end
	return offset.X * offset.X + offset.Y * offset.Y
end

local function makeNode(court: Court, def: Types.TreeNodeDef): Node
	local anchor = court.anchor
	local offset = Vector3.new(def.grid.X * spacing.X, anchor.Size.Y * 0.5, -def.grid.Y * spacing.Y)
	local part, underlight =
		TreeTile.slab(court.folder, anchor.CFrame * CFrame.new(offset), size, def.id, court.accent)
	local node: Node = {
		def = def,
		tile = nil,
		prompt = nil,
		part = part,
		underlight = underlight,
		view = nil,
		confirmedLevel = 0,
		confirmedUntil = 0,
		retryAt = 0,
	}
	Scope.new(part).onDestroy(function()
		if node.tile then
			Budget.detach(node.tile.surface)
		end
	end)
	return node
end

local function mount(courts: Folder, anchor: BasePart, zone: Types.ZoneId): Court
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
			court.nodes[def.id] = makeNode(court, def)
		end
	end
	local phase = 0
	for _, node in court.nodes do
		for _, parentId in node.def.requires do
			local parent = court.nodes[parentId]
			if parent then
				local shift = -anchor.CFrame.UpVector * 0.07
				local link = TreeLinks.new(
					folder,
					parent.underlight.Position + shift,
					node.underlight.Position + shift,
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
	position: Vector3?,
	cameraPosition: Vector3?,
	playerGui: PlayerGui,
	remote: RemoteEvent,
	notice: (string) -> ()
): (Node?, number)
	-- Include the full depth of the court when the player is near the anchor's far end.
	local near = position ~= nil
		and (position - court.anchor.Position).Magnitude
			<= Budget.DESTROY_RANGE + court.anchor.Size.Z
	local motion = not state.data.settings.reducedEffects
	local redraw = near and court.rendered ~= state
	local closest: Node? = nil
	local nearestDistance = math.huge
	local now = os.clock()
	for _, node in court.nodes do
		local distance = if near and position
			then (position - node.part.Position).Magnitude
			else math.huge
		local visible = distance <= Budget.ENABLE_RANGE
		local animate = motion and distance < MOTION_RANGE
		local tile = node.tile
		local mounted = false
		if tile and (distance > Budget.DESTROY_RANGE or tile.surface.Parent ~= playerGui) then
			Budget.detach(tile.surface)
			node.tile, node.prompt, node.view = nil, nil, nil
			tile = nil
		end
		if not tile and visible and position and now >= node.retryAt then
			local nextTile = TreeTile.mount(node.part, node.underlight, node.def, court.accent)
			if Budget.attach(nextTile.surface, playerGui, node.part, position) then
				tile, node.tile = nextTile, nextTile
				node.prompt = TreeInput.mount(
					nextTile,
					node.part,
					node.def.id,
					node.def.name,
					function()
						local view = node.view
						return if view then view.state else nil
					end,
					remote,
					notice
				)
				mounted = true
			else
				nextTile.surface:Destroy()
				node.retryAt = now + 1
			end
		end
		if tile and visible and (redraw or mounted or not tile.surface.Enabled) then
			local view = TreeTile.read(node.def, state.data, court.zone)
			node.view = { def = node.def, state = view, accent = court.accent }
			tile.render(view, state.stats.essenceTier, animate)
		elseif tile then
			tile.animate(animate)
		end
		if tile then
			tile.surface.Enabled = visible
		end
		node.part.LocalTransparencyModifier = if visible then 0 else 1
		node.underlight.LocalTransparencyModifier = node.part.LocalTransparencyModifier
		node.part.CanQuery = visible and tile ~= nil
		local view = node.view
		local prompt = node.prompt
		if prompt then
			prompt.Enabled = visible
				and view ~= nil
				and (view.state.buyable or view.state.zoneLocked)
			prompt.ActionText = if view and view.state.zoneLocked then "View Requirement" else "Buy"
		end
		if view and position and cameraPosition and distance <= 16 then
			local detail = detailDistance(node.part, position, cameraPosition)
			if detail and detail < nearestDistance then
				closest, nearestDistance = node, detail
			end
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
			distance < Budget.ENABLE_RANGE,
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
	local notice = require(script.Parent.NotifyController).showRequirement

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
						if node.tile then
							node.tile.pop(true, Theme.reduced())
						end
						break
					end
				end
			end)
	)

	local elapsed = 0
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < Budget.REFRESH then
			return
		end
		elapsed = 0
		local camera = Workspace.CurrentCamera
		local cameraPosition = if camera then camera.CFrame.Position else nil
		local state = StateController.get()
		local folder = WorldContext.folder("Trees")
		local position = WorldContext.position(player)
		local closest: Node? = nil
		local nearestDistance = math.huge
		for treeId, zoneId in zones do
			local zone: Types.ZoneId = zoneId :: Types.ZoneId
			local candidate = if folder then folder:FindFirstChild(treeId) else nil
			local court: Court? = courts[treeId]
			local unlocked = state ~= nil and state.data.zones[zone] == true
			local distance = if position
					and candidate
					and candidate:IsA("BasePart")
				then (position - candidate.Position).Magnitude
				else math.huge
			local margin = if candidate and candidate:IsA("BasePart") then candidate.Size.Z else 0
			if
				court
				and (
					not unlocked
					or court.anchor ~= candidate
					or distance > Budget.DESTROY_RANGE + margin
				)
			then
				court.folder:Destroy()
				courts[treeId] = nil
				court = nil
			end
			if
				not court
				and unlocked
				and candidate
				and candidate:IsA("BasePart")
				and distance <= Budget.ENABLE_RANGE + margin
			then
				court = mount(rendered, candidate, zone)
				courts[treeId] = court
			end
			if court and state then
				local node, tileDistance =
					renderCourt(court, state, position, cameraPosition, playerGui, remote, notice)
				if node and tileDistance < nearestDistance then
					closest, nearestDistance = node, tileDistance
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
