--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local COMET_SHARDS: Types.CurrencyId = "cometShards"

local Space = Config.Space
local ZONE = "comet_reach"
local LANDING_COUNT = 8
local CHECK_INTERVAL = 0.1
local rng = Random.new()

type Phase = "incoming" | "landed" | "claimed" | "faded"
type Comet = {
	id: number,
	position: Vector3,
	landsAt: number,
	fadesAt: number,
	landed: boolean,
	viewers: { [Player]: boolean },
	claimed: { [number]: boolean },
	nearSince: { [Player]: number },
}

local CometService = {}

function CometService.init() end

function CometService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local world = Workspace:WaitForChild("World")
	local landings = world:WaitForChild("Comets")
	local region = world:WaitForChild("Zones"):WaitForChild(ZONE)
	assert(region:IsA("BasePart"), "Comet Reach region must be a BasePart")

	local landingPositions: { Vector3 } = table.create(LANDING_COUNT)
	for index = 1, LANDING_COUNT do
		local anchor = landings:WaitForChild("Landing" .. index)
		assert(anchor:IsA("BasePart"), "Comet landing sites must be BaseParts")
		landingPositions[index] = anchor.CFrame:PointToWorldSpace(Vector3.yAxis * anchor.Size.Y / 2)
	end

	local comets: { [number]: Comet } = {}
	local visitors: { [Player]: boolean } = {}
	local lastRequest: { [Player]: number } = {}
	local cometEvent = Net.event("CometEvent")
	local function send(player: Player, comet: Comet, phase: Phase, at: number)
		cometEvent:FireClient(player, {
			id = comet.id,
			phase = phase,
			position = comet.position,
			at = at,
			by = if phase == "claimed" then player else nil,
		})
	end

	local claim = Net.event("ClaimComet").OnServerEvent
		:Connect(function(player, id: unknown, ...: unknown)
			local now = Workspace:GetServerTimeNow()
			local last = lastRequest[player]
			if player.Parent ~= Players or (last and now - last < CHECK_INTERVAL) then
				return
			end
			lastRequest[player] = now
			if select("#", ...) ~= 0 or typeof(id) ~= "number" or id < 1 or id % 1 ~= 0 then
				return
			end
			local comet = comets[id]
			if
				not comet
				or not comet.landed
				or now >= comet.fadesAt
				or comet.claimed[player.UserId]
			then
				return
			end

			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			local root = character and energy.getRoot(character)
			if
				not data
				or not stats
				or not root
				or not energy.isInsideRegion(root.Position, region)
				or not ((root.Position - comet.position).Magnitude <= Space.COMET_CLAIM_RANGE)
			then
				return
			end
			if not data.zones[ZONE] then
				requirements.notify(player, ZONE)
				return
			end

			local nearSince = comet.nearSince[player]
			if not nearSince or now - nearSince < Space.COMET_STABILIZE_TIME then
				return
			end
			local hot = now - comet.landsAt <= Space.COMET_HOT_WINDOW
			local gained = if hot
				then BigNum.mulNum(stats.space.cometValue, Space.COMET_HOT_MULTIPLIER)
				else stats.space.cometValue
			state.mutate(player, function(profile)
				comet.claimed[player.UserId] = true
				comet.nearSince[player] = nil
				profile.currencies[COMET_SHARDS] =
					BigNum.add(profile.currencies[COMET_SHARDS], gained)
				profile.counters.cometsClaimed = (profile.counters.cometsClaimed or 0) + 1
			end)
			if not comet.claimed[player.UserId] then
				return
			end
			send(player, comet, "claimed", now)
			Net.event("ActivityGain"):FireClient(player, {
				currency = "cometShards",
				amount = gained,
				position = comet.position,
			})
		end)

	local leaving = Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		visitors[player] = nil
		for _, comet in comets do
			comet.viewers[player] = nil
			comet.nearSince[player] = nil
		end
	end)
	local running = true
	script.Destroying:Once(function()
		running = false
		leaving:Disconnect()
		claim:Disconnect()
		table.clear(lastRequest)
		table.clear(visitors)
		table.clear(comets)
	end)

	local scheduledAt = Workspace:GetServerTimeNow()
	local nextId = 0
	while running do
		task.wait(CHECK_INTERVAL)
		if not running then
			break
		end
		table.clear(visitors)
		local interval = Space.BASE_COMET_INTERVAL
		for _, player in Players:GetPlayers() do
			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			local root = character and energy.getRoot(character)
			if data and stats and root and energy.isInsideRegion(root.Position, region) then
				if not data.zones[ZONE] then
					requirements.notify(player, ZONE)
					continue
				end
				visitors[player] = true
				-- A frequency upgrade accelerates the shared crash for players on this island.
				interval = math.min(interval, stats.space.cometInterval)
			end
		end

		local now = Workspace:GetServerTimeNow()
		if now - scheduledAt >= interval then
			scheduledAt = now
			if next(visitors) ~= nil then
				local landsAt = now + Space.COMET_WARNING
				local available = table.clone(landingPositions)
				for _, active in comets do
					local index = table.find(available, active.position)
					if index and active.fadesAt > landsAt then
						table.remove(available, index)
					end
				end
				if #available > 0 then
					nextId += 1
					comets[nextId] = {
						id = nextId,
						position = available[rng:NextInteger(1, #available)],
						landsAt = landsAt,
						fadesAt = landsAt + Space.COMET_LIFETIME,
						landed = false,
						viewers = {},
						claimed = {},
						nearSince = {},
					}
				end
			end
		end

		for id, comet in comets do
			if now >= comet.fadesAt then
				for player in comet.viewers do
					send(player, comet, "faded", comet.fadesAt)
				end
				comets[id] = nil
				continue
			end
			if not comet.landed and now >= comet.landsAt then
				comet.landed = true
				for player in comet.viewers do
					send(player, comet, "landed", comet.landsAt)
				end
			end
			for player in visitors do
				if not comet.viewers[player] and not comet.claimed[player.UserId] then
					comet.viewers[player] = true
					send(
						player,
						comet,
						if comet.landed then "landed" else "incoming",
						comet.landsAt
					)
					if not comet.landed then
						Net.event("Notify")
							:FireClient(player, { text = "Comet incoming!", kind = "info" })
					end
				end
			end
			if comet.landed then
				for player in comet.viewers do
					local character = if visitors[player] then player.Character else nil
					local root = character and energy.getRoot(character)
					if
						root
						and not comet.claimed[player.UserId]
						and (root.Position - comet.position).Magnitude
							<= Space.COMET_CLAIM_RANGE
					then
						comet.nearSince[player] = comet.nearSince[player] or now
					else
						comet.nearSince[player] = nil
					end
				end
			end
		end
	end
end

return CometService
