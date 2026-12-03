--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local STARDUST: Types.CurrencyId = "stardust"
local QUASAR_CORES: Types.CurrencyId = "quasarCores"

local Space = Config.Space
local ZONE = "starfall_isle"
local MAX_COLLECT_IDS = 200
local COLLECT_REQUEST_INTERVAL = 0.075
local GALAXY_REQUEST_INTERVAL = 0.25
local rng = Random.new()

type StarField = {
	items: { [number]: Types.ResourceSpawn },
	count: number,
	nextId: number,
	spawnedAt: number,
	lastCollect: number,
	lastFeed: number,
	lastEvolve: number,
}

local StarService = {}

local function newField(): StarField
	return {
		items = {},
		count = 0,
		nextId = -1,
		spawnedAt = os.clock(),
		lastCollect = -math.huge,
		lastFeed = -math.huge,
		lastEvolve = -math.huge,
	}
end

local function validBatch(payload: unknown, maxId: number): { number }?
	if typeof(payload) ~= "table" then
		return nil
	end
	local entries = payload :: { [unknown]: unknown }
	local length = #entries
	if length < 1 or length > MAX_COLLECT_IDS then
		return nil
	end
	local count = 0
	for key, id in entries do
		if
			typeof(key) ~= "number"
			or key < 1
			or key > length
			or key % 1 ~= 0
			or typeof(id) ~= "number"
			or id < 1
			or id > maxId
			or id % 2 ~= 1
		then
			return nil
		end
		count += 1
	end
	return if count == length then entries :: { number } else nil
end

local function feedXp(galaxy: Types.GalaxyState, xp: Types.BigNum)
	local maxLevel = Space.GALAXY_STAGES[galaxy.stage].maxLevel
	local remaining = BigNum.add(galaxy.xp, xp)
	while galaxy.level < maxLevel do
		local cost = Formulas.galaxyLevelXp(galaxy.stage, galaxy.level)
		if BigNum.lt(remaining, cost) then
			galaxy.xp = remaining
			return
		end
		remaining = BigNum.sub(remaining, cost)
		galaxy.level += 1
	end
	galaxy.xp = BigNum.zero()
end

local function sendGalaxy(player: Player, galaxy: Types.GalaxyState, quasar: Types.BigNum?)
	Net.event("GalaxyChanged"):FireClient(player, {
		stage = galaxy.stage,
		level = galaxy.level,
		xp = galaxy.xp,
		evolved = quasar ~= nil,
		quasar = quasar,
	})
end

function StarService.init() end

function StarService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local world = Workspace:WaitForChild("World")
	local field = world:WaitForChild("Fields"):WaitForChild("star_field")
	local pad = world:WaitForChild("Pads"):WaitForChild("GalaxyFeed")
	local region = world:WaitForChild("Zones"):WaitForChild(ZONE)
	assert(
		field:IsA("BasePart") and pad:IsA("BasePart") and region:IsA("BasePart"),
		"Starfall anchors must be BaseParts"
	)

	local fields: { [Player]: StarField } = {}
	local collect = Net.event("CollectResource").OnServerEvent
		:Connect(function(player, payload: unknown, ...: unknown)
			local stars = fields[player]
			local now = os.clock()
			if not stars or now - stars.lastCollect < COLLECT_REQUEST_INTERVAL then
				return
			end
			stars.lastCollect = now
			if select("#", ...) ~= 0 then
				return
			end
			local requested = validBatch(payload, stars.nextId)
			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			local root = character and energy.getRoot(character)
			if
				not requested
				or not data
				or not data.zones[ZONE]
				or not stats
				or not root
				or not energy.isInsideRegion(root.Position, region)
			then
				return
			end

			local range = stats.collectRange + Config.COLLECT_RANGE_TOLERANCE
			local accepted: { number } = {}
			local totalPosition = Vector3.zero
			for _, id in requested do
				local item = stars.items[id]
				if item and (item.position - root.Position).Magnitude <= range then
					stars.items[id] = nil
					table.insert(accepted, id)
					totalPosition += item.position
				end
			end
			local count = #accepted
			if count == 0 then
				return
			end
			stars.count -= count
			local gained = BigNum.mulNum(stats.space.stardustValue, count)
			state.mutate(player, function(profile)
				profile.currencies[STARDUST] = BigNum.add(profile.currencies[STARDUST], gained)
				profile.counters.starsCollected = (profile.counters.starsCollected or 0) + count
			end)
			Net.event("ResourceCollected"):FireClient(player, accepted, "star", gained)
			Net.event("ActivityGain"):FireClient(player, {
				currency = "stardust",
				amount = gained,
				position = totalPosition / count,
			})
		end)

	local feed = Net.event("FeedGalaxy").OnServerEvent:Connect(function(player, ...: unknown)
		local stars = fields[player]
		local now = os.clock()
		if not stars or now - stars.lastFeed < GALAXY_REQUEST_INTERVAL then
			return
		end
		stars.lastFeed = now
		local character = player.Character
		local data = state.get(player)
		local stats = state.getStats(player)
		if
			select("#", ...) ~= 0
			or not data
			or not data.zones[ZONE]
			or not stats
			or not character
			or not energy.isStandingOnPad(character, pad)
			or data.currencies[STARDUST].m <= 0
			or data.galaxy.level >= Space.GALAXY_STAGES[data.galaxy.stage].maxLevel
		then
			return
		end
		state.mutate(player, function(profile)
			local xp = BigNum.mulNum(profile.currencies[STARDUST], stats.space.galaxyFeedMult)
			profile.currencies[STARDUST] = BigNum.zero()
			feedXp(profile.galaxy, xp)
		end)
		sendGalaxy(player, data.galaxy, nil)
	end)

	local evolve = Net.event("EvolveGalaxy").OnServerEvent:Connect(function(player, ...: unknown)
		local stars = fields[player]
		local now = os.clock()
		if not stars or now - stars.lastEvolve < GALAXY_REQUEST_INTERVAL then
			return
		end
		stars.lastEvolve = now
		local data = state.get(player)
		local stats = state.getStats(player)
		local character = player.Character
		local root = character and energy.getRoot(character)
		if
			select("#", ...) ~= 0
			or not data
			or not data.zones[ZONE]
			or not stats
			or not root
			or not energy.isInsideRegion(root.Position, region)
			or data.galaxy.stage >= #Space.GALAXY_STAGES
			or data.galaxy.level ~= Space.GALAXY_STAGES[data.galaxy.stage].maxLevel
		then
			return
		end
		local gained = stats.space.quasarPerEvolve
		state.mutate(player, function(profile)
			profile.galaxy.stage += 1
			profile.galaxy.level = 0
			profile.galaxy.xp = BigNum.zero()
			profile.currencies[QUASAR_CORES] = BigNum.add(profile.currencies[QUASAR_CORES], gained)
			profile.counters.evolutions = (profile.counters.evolutions or 0) + 1
		end)
		sendGalaxy(player, data.galaxy, gained)
		Net.event("ActivityGain"):FireClient(player, {
			currency = "quasarCores",
			amount = gained,
			position = pad.Position,
		})
	end)

	local leaving = Players.PlayerRemoving:Connect(function(player)
		fields[player] = nil
	end)
	local running = true
	script.Destroying:Once(function()
		running = false
		leaving:Disconnect()
		collect:Disconnect()
		feed:Disconnect()
		evolve:Disconnect()
		table.clear(fields)
	end)

	while running do
		task.wait(Space.MIN_STAR_INTERVAL / 2)
		if not running then
			break
		end
		local now = os.clock()
		local half = field.Size * 0.5
		for _, player in Players:GetPlayers() do
			local data = state.get(player)
			local stats = state.getStats(player)
			if not data or not data.zones[ZONE] or not stats then
				continue
			end
			local stars = fields[player]
			if not stars then
				stars = newField()
				fields[player] = stars
			end
			local interval = stats.space.starSpawnInterval
			if stars.count >= stats.space.starCapacity then
				stars.spawnedAt = now
				continue
			end
			if now - stars.spawnedAt < interval then
				continue
			end
			-- Stars and wisps share the removal event, so use disjoint odd/even IDs.
			stars.nextId += 2
			stars.count += 1
			stars.spawnedAt = math.max(now - interval, stars.spawnedAt + interval)
			local spawn: Types.ResourceSpawn = {
				id = stars.nextId,
				kind = "star",
				position = field.CFrame:PointToWorldSpace(
					Vector3.new(
						rng:NextNumber(-half.X, half.X),
						half.Y,
						rng:NextNumber(-half.Z, half.Z)
					)
				),
			}
			stars.items[spawn.id] = spawn
			Net.event("ResourceSpawned"):FireClient(player, { spawn })
		end
	end
end

return StarService
