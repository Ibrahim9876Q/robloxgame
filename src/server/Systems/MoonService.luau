--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local LunarMining = require(Shared.LunarMining)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local Space = Config.Space
local MOONSTONE: Types.CurrencyId = "moonstone"
local ZONE = "lunar_crater"
local CHECK_INTERVAL = 0.25
local REQUEST_INTERVAL = 0.10

type Mine = {
	character: Model?,
	respawnAt: { [number]: number },
	carried: number,
	lastPickup: number,
}

local mines: { [Player]: Mine } = {}
local MoonService = {}

function MoonService.dropCargo(player: Player)
	local mine = mines[player]
	if mine and mine.carried > 0 then
		mine.carried = 0
		Net.event("MoonNodes"):FireClient(player, {}, 0)
	end
end

function MoonService.init() end

function MoonService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local world = workspace:WaitForChild("World")
	local moon = world:WaitForChild("Moon")
	local region = world:WaitForChild("Zones"):WaitForChild(ZONE)
	local refinery = moon:WaitForChild("Refinery")
	assert(region:IsA("BasePart") and refinery:IsA("BasePart"), "Missing Lunar Crater anchors")

	local positions: { Vector3 } = table.create(Space.MOON_NODE_COUNT)
	for id = 1, Space.MOON_NODE_COUNT do
		local anchor = moon:WaitForChild("Node" .. id)
		assert(anchor:IsA("BasePart"), "Moon nodes must be BaseParts")
		positions[id] = anchor.CFrame:PointToWorldSpace(Vector3.yAxis * anchor.Size.Y / 2)
	end

	local lastRequest: { [Player]: number } = {}
	local nodesChanged = Net.event("MoonNodes")
	local notice = Net.event("Notify")
	local pickup = Net.event("MineNode").OnServerEvent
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
			local mine = mines[player]
			if
				not data
				or not stats
				or not root
				or not mine
				or mine.character ~= character
				or not energy.isInsideRegion(root.Position, region)
				or not ((root.Position - positions[id]).Magnitude <= Space.MINE_RANGE)
			then
				return
			end
			if not data.zones[ZONE] then
				requirements.notify(player, ZONE)
				return
			end
			if
				mine.carried >= Space.MOON_CARRY_CAPACITY
				or mine.respawnAt[id]
				or now - mine.lastPickup < stats.space.mineInterval
			then
				return
			end

			mine.lastPickup = now
			mine.respawnAt[id] = now + Space.MOON_NODE_RESPAWN
			mine.carried += 1
			nodesChanged:FireClient(player, { { id = id, available = false } }, mine.carried)
		end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RefineOre"
	prompt.ActionText = "Deposit ore"
	prompt.ObjectText = "Lunar Refinery"
	prompt.MaxActivationDistance = Space.MOON_REFINE_RANGE
	prompt.RequiresLineOfSight = false
	local depositing = prompt.Triggered:Connect(function(player)
		local now = os.clock()
		if
			player.Parent ~= Players
			or now - (lastRequest[player] or -math.huge) < REQUEST_INTERVAL
		then
			return
		end
		lastRequest[player] = now
		local data = state.get(player)
		local stats = state.getStats(player)
		local character = player.Character
		local root = character and energy.getRoot(character)
		if
			not data
			or not stats
			or not root
			or not energy.isInsideRegion(root.Position, region)
			or not ((root.Position - refinery.Position).Magnitude <= Space.MOON_REFINE_RANGE)
		then
			return
		end
		if not data.zones[ZONE] then
			requirements.notify(player, ZONE)
			return
		end
		local mine = mines[player]
		if not mine or mine.character ~= character or mine.carried == 0 then
			notice:FireClient(
				player,
				{ text = "Pick up moon ore in the crater first.", kind = "info" }
			)
			return
		end

		local amount = mine.carried
		local gained = BigNum.mulNum(stats.space.moonstonePerHit, Space.MOON_ORE_GRADE * amount)
		state.mutate(player, function(profile)
			mine.carried = 0
			profile.currencies[MOONSTONE] = BigNum.add(profile.currencies[MOONSTONE], gained)
			profile.counters.nodesMined = (profile.counters.nodesMined or 0) + amount
		end)
		if mine.carried == 0 then
			nodesChanged:FireClient(player, {}, 0)
			Net.event("ActivityGain"):FireClient(
				player,
				{ currency = "moonstone", amount = gained, position = refinery.Position }
			)
		end
	end)
	prompt.Parent = refinery

	local leaving = Players.PlayerRemoving:Connect(function(player)
		mines[player] = nil
		lastRequest[player] = nil
	end)
	local running = true
	script.Destroying:Once(function()
		running = false
		leaving:Disconnect()
		pickup:Disconnect()
		depositing:Disconnect()
		prompt:Destroy()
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
			local data = state.get(player)
			local character = player.Character
			local root = character and energy.getRoot(character)
			local mine = mines[player]
			local inside = root ~= nil and energy.isInsideRegion(root.Position, region)
			if mine then
				if
					mine.character ~= character
					or not inside
					or not data
					or not data.zones[ZONE]
				then
					MoonService.dropCargo(player)
				end
				mine.character = character
				local batch: { LunarMining.NodeUpdate }? = nil
				for id, at in mine.respawnAt do
					if now >= at then
						mine.respawnAt[id] = nil
						local updates = batch or {}
						table.insert(updates, { id = id, available = true })
						batch = updates
					end
				end
				if batch then
					nodesChanged:FireClient(player, batch, mine.carried)
				end
			elseif data and data.zones[ZONE] and inside then
				local batch: { LunarMining.NodeUpdate } = table.create(Space.MOON_NODE_COUNT)
				for id = 1, Space.MOON_NODE_COUNT do
					batch[id] = { id = id, available = true }
				end
				mines[player] =
					{ character = character, respawnAt = {}, carried = 0, lastPickup = -math.huge }
				nodesChanged:FireClient(player, batch, 0)
			end
		end
	end
end

return MoonService
