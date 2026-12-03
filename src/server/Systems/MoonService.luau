--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local MOONSTONE: Types.CurrencyId = "moonstone"

local Space = Config.Space
local ZONE = "lunar_crater"
local CHECK_INTERVAL = 0.25
local REQUEST_INTERVAL = 0.05
local BREAK_MULTIPLIER = 3

type Node = { id: number, hp: number, maxHp: number }
type Mine = {
	nodes: { Node },
	respawnAt: { [number]: number },
	lastHit: number,
}

local MoonService = {}

function MoonService.init() end

function MoonService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local world = Workspace:WaitForChild("World")
	local moon = world:WaitForChild("Moon")
	local region = world:WaitForChild("Zones"):WaitForChild(ZONE)
	assert(region:IsA("BasePart"), "Lunar Crater region must be a BasePart")

	local positions: { Vector3 } = table.create(Space.MOON_NODE_COUNT)
	for id = 1, Space.MOON_NODE_COUNT do
		local anchor = moon:WaitForChild("Node" .. id)
		assert(anchor:IsA("BasePart"), "Moon nodes must be BaseParts")
		positions[id] = anchor.CFrame:PointToWorldSpace(Vector3.yAxis * anchor.Size.Y / 2)
	end

	local mines: { [Player]: Mine } = {}
	local lastRequest: { [Player]: number } = {}
	local nodesChanged = Net.event("MoonNodes")
	local mining = Net.event("MineNode").OnServerEvent
		:Connect(function(player, id: unknown, ...: unknown)
			local now = os.clock()
			if
				player.Parent ~= Players
				or now - (lastRequest[player] or -math.huge) < REQUEST_INTERVAL
			then
				return
			end
			lastRequest[player] = now
			if
				select("#", ...) ~= 0
				or typeof(id) ~= "number"
				or id < 1
				or id > Space.MOON_NODE_COUNT
				or id % 1 ~= 0
			then
				return
			end

			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			local root = character and energy.getRoot(character)
			local position = positions[id]
			if
				not data
				or not stats
				or not root
				or not ((root.Position - position).Magnitude <= Space.MINE_RANGE)
			then
				return
			end
			if not data.zones[ZONE] then
				requirements.notify(player, ZONE)
				return
			end
			local mine = mines[player]
			if not mine or now - mine.lastHit < stats.space.mineInterval then
				return
			end
			local node = mine.nodes[id]
			if node.hp <= 0 then
				return
			end

			mine.lastHit = now
			node.hp -= 1
			local broken = node.hp == 0
			local gained = if broken
				then BigNum.mulNum(stats.space.moonstonePerHit, BREAK_MULTIPLIER)
				else stats.space.moonstonePerHit
			if broken then
				mine.respawnAt[id] = now + Space.MOON_NODE_RESPAWN
			end
			state.mutate(player, function(profile)
				profile.currencies[MOONSTONE] = BigNum.add(profile.currencies[MOONSTONE], gained)
				if broken then
					profile.counters.nodesMined = (profile.counters.nodesMined or 0) + 1
				end
			end)
			nodesChanged:FireClient(player, { node })
			Net.event("ActivityGain"):FireClient(player, {
				currency = "moonstone",
				amount = gained,
				position = position,
			})
		end)

	local leaving = Players.PlayerRemoving:Connect(function(player)
		mines[player] = nil
		lastRequest[player] = nil
	end)
	local running = true
	script.Destroying:Once(function()
		running = false
		leaving:Disconnect()
		mining:Disconnect()
		table.clear(mines)
		table.clear(lastRequest)
	end)

	while running do
		task.wait(CHECK_INTERVAL)
		if not running then
			break
		end
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local mine = mines[player]
			if mine then
				if next(mine.respawnAt) == nil then
					continue
				end
				local respawned: { Node } = {}
				for id, at in mine.respawnAt do
					if now >= at then
						mine.respawnAt[id] = nil
						local node = mine.nodes[id]
						node.hp = node.maxHp
						table.insert(respawned, node)
					end
				end
				if #respawned > 0 then
					nodesChanged:FireClient(player, respawned)
				end
				continue
			end

			local data = state.get(player)
			local character = player.Character
			local root = character and energy.getRoot(character)
			if not data or not root or not energy.isInsideRegion(root.Position, region) then
				continue
			end
			if not data.zones[ZONE] then
				for _, position in positions do
					if (root.Position - position).Magnitude <= Space.MINE_RANGE then
						requirements.notify(player, ZONE)
						break
					end
				end
				continue
			end
			local nodes: { Node } = table.create(Space.MOON_NODE_COUNT)
			for id = 1, Space.MOON_NODE_COUNT do
				nodes[id] = { id = id, hp = Space.MOON_NODE_HP, maxHp = Space.MOON_NODE_HP }
			end
			mines[player] = { nodes = nodes, respawnAt = {}, lastHit = -math.huge }
			nodesChanged:FireClient(player, nodes)
		end
	end
end

return MoonService
