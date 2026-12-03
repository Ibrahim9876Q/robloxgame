--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

type StateApi = typeof(require(script.Parent.StateService))
type PadCheck = (Model, BasePart) -> boolean
type AltarSession = {
	character: Model?,
	elapsed: number,
	pending: { [string]: number },
}

local MAX_REAL_ROLLS = 500
local RARE_CHANCE = 1000
local REPORT_INTERVAL = 1
local CHECK_INTERVAL = Config.MIN_RUNE_INTERVAL / 2
local DUST_CURRENCY: Types.CurrencyId = "runeDust"
local rng = Random.new()

local RuneService = {}
local sessions: { [Player]: AltarSession } = {}
local runes = table.clone(Config.Runes)
table.sort(runes, function(a: Types.RuneDef, b: Types.RuneDef): boolean
	return a.chance > b.chance
end)

local function rollCounts(bulk: number, luck: number): { [string]: number }
	local counts: { [string]: number } = {}
	local realRolls = math.min(bulk, MAX_REAL_ROLLS)
	for _ = 1, realRolls do
		local id = Formulas.rollRune(luck, rng)
		counts[id] = (counts[id] or 0) + 1
	end
	local overflow = bulk - realRolls
	if overflow > 0 then
		-- Round cumulative expectations with one random offset to preserve the total.
		local roundingOffset = rng:NextNumber()
		local survival = 1
		local assigned = 0
		for index, rune in runes do
			survival *= 1 - math.min(1, luck / rune.chance)
			local boundary = if index == #runes
				then overflow
				else math.min(overflow, math.floor(overflow * (1 - survival) + roundingOffset))
			local count = boundary - assigned
			if count > 0 then
				counts[rune.id] = (counts[rune.id] or 0) + count
			end
			assigned = boundary
		end
	end
	return counts
end

local function openRunes(
	player: Player,
	session: AltarSession,
	state: StateApi,
	stats: Types.DerivedStats
)
	local bulk = math.floor(stats.runeBulk)
	if bulk <= 0 then
		return
	end
	local counts = rollCounts(bulk, stats.runeLuck)
	local dust = BigNum.mulNum(BigNum.new(bulk), stats.runeDustMult)
	local discovered: { Types.RuneDef } = {}
	state.mutate(player, function(data)
		for _, rune in runes do
			local count = counts[rune.id]
			if count then
				local owned = data.runes[rune.id] or 0
				if owned == 0 then
					table.insert(discovered, rune)
				end
				data.runes[rune.id] = owned + count
			end
		end
		data.runesOpenedTotal += bulk
		local balance = data.currencies[DUST_CURRENCY]
		data.currencies[DUST_CURRENCY] = BigNum.add(balance, dust)
	end)
	for id, count in counts do
		session.pending[id] = (session.pending[id] or 0) + count
	end
	for _, rune in discovered do
		Net.event("Notify"):FireClient(player, {
			text = `Discovered {rune.name}!`,
			kind = if rune.chance >= RARE_CHANCE then "rare" else "success",
			color = rune.color,
		})
	end
end

local function updatePlayer(
	player: Player,
	pad: BasePart,
	isStandingOn: PadCheck,
	state: StateApi,
	dt: number
)
	local data = state.get(player)
	local stats = state.getStats(player)
	local character = player.Character
	local session = sessions[player]
	if
		not data
		or not data.zones.rune_sanctum
		or not stats
		or not character
		or not isStandingOn(character, pad)
	then
		if session then
			session.character = nil
			session.elapsed = 0
		end
		return
	end
	if not session then
		session = { character = character, elapsed = 0, pending = {} }
		sessions[player] = session
	elseif session.character ~= character then
		session.character = character
		session.elapsed = 0
	else
		session.elapsed += dt
		if session.elapsed >= stats.runeInterval then
			session.elapsed %= stats.runeInterval
			openRunes(player, session, state, stats)
		end
	end
end

function RuneService.init() end

function RuneService.start()
	local state = require(script.Parent.StateService)
	local energyService = require(script.Parent.EnergyService)
	local pad = Workspace:WaitForChild("World"):WaitForChild("Pads"):WaitForChild("RuneAltar")
	assert(pad:IsA("BasePart"), "World.Pads.RuneAltar must be a BasePart")
	local players: { [Player]: boolean } = {}
	local joined = Players.PlayerAdded:Connect(function(player)
		players[player] = true
	end)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		players[player] = nil
		sessions[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		players[player] = true
	end
	local elapsed, reportElapsed = 0, 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		reportElapsed += dt
		if elapsed >= CHECK_INTERVAL then
			for player in players do
				updatePlayer(player, pad, energyService.isStandingOnPad, state, elapsed)
			end
			elapsed = 0
		end
		if reportElapsed >= REPORT_INTERVAL then
			reportElapsed %= REPORT_INTERVAL
			local opened = Net.event("RunesOpened")
			for player, session in sessions do
				if next(session.pending) ~= nil then
					opened:FireClient(player, session.pending)
					table.clear(session.pending)
				end
				if not session.character then
					sessions[player] = nil
				end
			end
		end
	end)
	script.Destroying:Once(function()
		joined:Disconnect()
		leaving:Disconnect()
		heartbeat:Disconnect()
		table.clear(players)
		table.clear(sessions)
	end)
end

return RuneService
