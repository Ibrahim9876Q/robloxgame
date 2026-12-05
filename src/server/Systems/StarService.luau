--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local StarChain = require(Shared.StarChain)
local Types = require(Shared.Types)
local GalaxyFeeding = require(script.Parent.GalaxyFeeding)

local STARDUST: Types.CurrencyId = "stardust"
local QUASAR_CORES: Types.CurrencyId = "quasarCores"

local Space = Config.Space
local ZONE = "starfall_isle"
local MAX_COLLECT_IDS = 200
local COLLECT_REQUEST_INTERVAL = 0.075
local GALAXY_REQUEST_INTERVAL = 0.25
local STAR_FALL_TIME = 1.2
local rng = Random.new()

type FallingStar = { position: Vector3, landsAt: number }
type StarField = {
	items: { [number]: FallingStar },
	count: number,
	nextId: number,
	spawnedAt: number,
	hasVisited: boolean,
	lastCollect: number,
	lastFeed: number,
	lastEvolve: number,
	chainStep: number,
	chainAt: number,
	chainPosition: Vector3,
}

local StarService = {}

local function newField(): StarField
	return {
		items = {},
		count = 0,
		nextId = -1,
		spawnedAt = os.clock(),
		hasVisited = false,
		lastCollect = -math.huge,
		lastFeed = -math.huge,
		lastEvolve = -math.huge,
		chainStep = 0,
		chainAt = -math.huge,
		chainPosition = Vector3.zero,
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

local function landingPosition(field: BasePart, near: Vector3?, collectRange: number): Vector3
	local frame = field.CFrame
	local half = field.Size * 0.5
	if near then
		local point = frame:PointToObjectSpace(near)
		local height = point.Y - half.Y
		if
			math.abs(point.X) <= half.X
			and math.abs(point.Z) <= half.Z
			and math.abs(height) < collectRange
		then
			-- An inscribed square keeps even a corner landing within pickup range.
			local spread = math.sqrt((collectRange ^ 2 - height ^ 2) / 2)
			return frame:PointToWorldSpace(
				Vector3.new(
					rng:NextNumber(
						math.max(-half.X, point.X - spread),
						math.min(half.X, point.X + spread)
					),
					half.Y,
					rng:NextNumber(
						math.max(-half.Z, point.Z - spread),
						math.min(half.Z, point.Z + spread)
					)
				)
			)
		end
	end
	return frame:PointToWorldSpace(
		Vector3.new(rng:NextNumber(-half.X, half.X), half.Y, rng:NextNumber(-half.Z, half.Z))
	)
end

local function sendGalaxy(
	player: Player,
	galaxy: Types.GalaxyState,
	quasar: Types.BigNum?,
	stardustSpent: Types.BigNum?
)
	Net.event("GalaxyChanged"):FireClient(player, {
		stage = galaxy.stage,
		level = galaxy.level,
		xp = galaxy.xp,
		evolved = quasar ~= nil,
		quasar = quasar,
		stardustSpent = stardustSpent,
	})
end

function StarService.init() end

function StarService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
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
				or not stats
				or not root
				or not energy.isInsideRegion(root.Position, region)
			then
				return
			end
			if not data.zones[ZONE] then
				requirements.notify(player, ZONE)
				return
			end

			local range = stats.collectRange + Config.COLLECT_RANGE_TOLERANCE
			local serverTime = Workspace:GetServerTimeNow()
			local accepted: { number } = {}
			local totalPosition = Vector3.zero
			for _, id in requested do
				local item = stars.items[id]
				if
					item
					and serverTime >= item.landsAt
					and (item.position - root.Position).Magnitude <= range
				then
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
			local previousStep = stars.chainStep
			local step, advanced, multiplier = StarChain.advance(
				previousStep,
				now - stars.chainAt,
				(root.Position - stars.chainPosition).Magnitude
			)
			if advanced then
				stars.chainStep, stars.chainAt, stars.chainPosition = step, now, root.Position
			end
			local gained = BigNum.mulNum(stats.space.stardustValue, count * multiplier)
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
			if advanced and step == Space.STAR_CHAIN_BONUS_AT and previousStep < step then
				Net.event("Notify"):FireClient(
					player,
					{ text = "Star Chain active! Keep moving between stars.", kind = "info" }
				)
			end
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
			or not stats
			or not character
			or not energy.isStandingOnPad(character, pad)
		then
			return
		end
		if not data.zones[ZONE] then
			requirements.notify(player, ZONE, "galaxy")
			return
		end
		if
			data.currencies[STARDUST].m <= 0
			or data.galaxy.level >= Space.GALAXY_STAGES[data.galaxy.stage].maxLevel
		then
			return
		end
		local spent: Types.BigNum? = nil
		state.mutate(player, function(profile)
			local balance = profile.currencies[STARDUST]
			local cost = GalaxyFeeding.feed(profile.galaxy, balance, stats.space.galaxyFeedMult)
			profile.currencies[STARDUST] = BigNum.sub(balance, cost)
			spent = cost
		end)
		if spent then
			sendGalaxy(player, data.galaxy, nil, spent)
		end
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
			or not stats
			or not root
			or not energy.isInsideRegion(root.Position, region)
		then
			return
		end
		if not data.zones[ZONE] then
			requirements.notify(player, ZONE, "galaxy")
			return
		end
		if
			data.galaxy.stage >= #Space.GALAXY_STAGES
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
		sendGalaxy(player, data.galaxy, gained, nil)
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
		for _, player in Players:GetPlayers() do
			local data = state.get(player)
			local stats = state.getStats(player)
			if not data or not stats then
				continue
			end
			local character = player.Character
			local root = character and energy.getRoot(character)
			if not data.zones[ZONE] then
				if character and energy.isStandingOnPad(character, pad) then
					requirements.notify(player, ZONE, "galaxy")
				elseif root and energy.isInsideRegion(root.Position, region) then
					requirements.notify(player, ZONE)
				end
				continue
			end
			local stars = fields[player]
			if not stars then
				stars = newField()
				fields[player] = stars
			end
			local interval = stats.space.starSpawnInterval
			local capacity = stats.space.starCapacity
			if not root or not energy.isInsideRegion(root.Position, region) then
				stars.chainStep = 0
				if stars.count >= capacity then
					stars.spawnedAt = now
				end
				continue
			end

			-- Save up to one field's worth of drops while the player is away and
			-- guarantee an opening burst on the first visit.
			local due = math.floor((now - stars.spawnedAt) / interval)
			if not stars.hasVisited then
				due = math.max(due, math.ceil(STAR_FALL_TIME / interval) + 1)
				stars.hasVisited = true
			end
			if due == 0 then
				continue
			end
			local startedAt = Workspace:GetServerTimeNow()
			local landsAt = startedAt + STAR_FALL_TIME
			local room = capacity - stars.count
			if room < 0 then
				continue
			elseif room == 0 then
				-- Keep the rain going in a full field by replacing its oldest landed star.
				local oldest: number? = nil
				for id, item in stars.items do
					if item.landsAt <= startedAt and (not oldest or id < oldest) then
						oldest = id
					end
				end
				if not oldest then
					continue
				end
				stars.items[oldest] = nil
				stars.count -= 1
				room = 1
				Net.event("ResourceRemoved"):FireClient(player, { oldest })
			end
			local count = math.min(due, room)
			stars.spawnedAt = now - (now - stars.spawnedAt) % interval
			local batch: { Types.ResourceSpawn } = table.create(count)
			for index = 1, count do
				-- Stars and wisps share the removal event, so use disjoint odd/even IDs.
				stars.nextId += 2
				local near = if stars.nextId % 4 == 1 then root.Position else nil
				local position = landingPosition(field, near, stats.collectRange)
				batch[index] = { id = stars.nextId, kind = "star", position = position }
				stars.items[stars.nextId] = { position = position, landsAt = landsAt }
			end
			stars.count += count
			Net.event("ResourceSpawned")
				:FireClient(player, batch, { startedAt = startedAt, landsAt = landsAt })
		end
	end
end

return StarService
