--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Leaderboards = require(Shared.GlobalLeaderboard)
local Net = require(Shared.Net)
local ProfileSchema = require(Shared.ProfileSchema)
local Shop = require(Shared.Config.Shop)
local Signal = require(Shared.Util.Signal)
local Stats = require(Shared.Stats)
local Types = require(Shared.Types)

type ResetKind = "rebirth" | "ascend" | "transcend"
type Profile = {
	data: Types.ProfileData,
	stats: Types.DerivedStats,
	dirty: boolean,
	closing: boolean,
	sentAt: number,
	playTimeAt: number,
	auraSentAt: number,
	essenceDisplay: StringValue,
	ascensionsDisplay: IntValue,
	rebirthsDisplay: IntValue,
	leaderstats: Folder,
	offlineAward: Types.BigNum?,
}

local SNAPSHOT_INTERVAL = 0.2
local REQUEST_INTERVAL = 0.5
local AURA_INTERVAL = 1
local ZERO = table.freeze(BigNum.zero())
local ESSENCE: Types.CurrencyId = "essence"
local profiles: { [Player]: Profile } = {}
local requestedAt: { [Player]: number } = {}
local connections: { RBXScriptConnection } = {}
local stopped = false

local StateService = {
	loaded = Signal.new() :: Signal.Signal<Player>,
	changed = Signal.new() :: Signal.Signal<Player>,
	removing = Signal.new() :: Signal.Signal<Player>,
	statsChanged = Signal.new() :: Signal.Signal<Player, Types.DerivedStats>,
	progressReset = Signal.new() :: Signal.Signal<Player, ResetKind>,
	offlineEarned = Signal.new() :: Signal.Signal<Player, Types.BigNum>,
}

local function applyCurrency(
	data: Types.PlayerData,
	currency: Types.CurrencyId,
	amount: Types.BigNum
)
	data.currencies[currency] = BigNum.max(ZERO, BigNum.add(data.currencies[currency], amount))
	if currency == "essence" and amount.m > 0 then
		data.essenceThisAscension = BigNum.add(data.essenceThisAscension, amount)
		data.essenceLifetime = BigNum.add(data.essenceLifetime, amount)
	end
end

local function mirror(player: Player, profile: Profile)
	player:SetAttribute("Title", profile.data.equippedTitle)
	player:SetAttribute("EssenceTier", profile.stats.essenceTier)
	if player:GetAttribute("RobuxSpent") ~= profile.data.robuxSpent then
		player:SetAttribute("RobuxSpent", profile.data.robuxSpent)
	end
	if player:GetAttribute("Class") ~= profile.data.classId then
		player:SetAttribute("Class", profile.data.classId)
	end
	profile.essenceDisplay.Value = BigNum.format(profile.data.currencies[ESSENCE])
	profile.ascensionsDisplay.Value = profile.data.ascensions
	profile.rebirthsDisplay.Value = profile.data.rebirthsLifetime
end

local function mirrorAuraPower(player: Player, profile: Profile, now: number)
	if now - profile.auraSentAt < AURA_INTERVAL then
		return
	end
	local power = math.round(profile.stats.auraPower * 100) / 100
	if player:GetAttribute("AuraPower") ~= power then
		player:SetAttribute("AuraPower", power)
		profile.auraSentAt = now
	end
end

local function snapshot(player: Player, profile: Profile, now: number)
	local payload: Types.ClientState = {
		data = ProfileSchema.clientData(profile.data),
		stats = profile.stats,
		serverTime = workspace:GetServerTimeNow(),
	}
	profile.dirty = false
	profile.sentAt = now
	Net.event("StateSnapshot"):FireClient(player, payload)
	local award = profile.offlineAward
	if award and requestedAt[player] then
		profile.offlineAward = nil
		StateService.offlineEarned:Fire(player, award)
	end
end

local function accruePlayTime(profile: Profile, now: number)
	local elapsed = math.floor(now - profile.playTimeAt)
	if elapsed > 0 then
		profile.playTimeAt += elapsed
		profile.data.playTime += elapsed
		local timestamp = os.time()
		local counters = profile.data.counters
		Leaderboards.accrue(counters, elapsed, timestamp)
		for _, surge in Shop.Surges do
			local paidCounter = surge.paidSecondsCounter
			local remaining = if paidCounter then counters[paidCounter] or 0 else 0
			if paidCounter and remaining > 0 then
				-- Active token time plays first, so it cannot consume paid time.
				local consumed = math.clamp(timestamp - (counters[surge.counter] or 0), 0, elapsed)
				counters[paidCounter] = math.max(0, remaining - consumed)
			end
		end
		profile.dirty = true
	end
end

local function attach(player: Player, data: Types.ProfileData)
	local now = os.clock()
	local savedPerks = Shop.savedPerks(data.counters)
	Stats.setOwnedPasses(data, savedPerks)
	local timestamp = os.time()
	local stats = Stats.compute(data, timestamp)
	local offlineStats = table.clone(stats)
	for _, surge in Shop.Surges do
		if
			surge.stat == "essenceMult"
			and Stats.surgeExpiry(data, surge, timestamp) > timestamp
		then
			offlineStats.essenceValue =
				BigNum.mulNum(offlineStats.essenceValue, 1 / surge.multiplier)
		end
	end
	local offline = Formulas.offlineEarnings(data, offlineStats, timestamp - data.lastOnline)
	local award: Types.BigNum? = nil
	if offline.m > 0 then
		applyCurrency(data, "essence", offline)
		if Shop.EssencePass.id and not savedPerks[Shop.EssencePass.key] then
			data.offlineEssencePending = BigNum.add(data.offlineEssencePending or ZERO, offline)
		end
		stats = Stats.compute(data)
		award = offline
	end

	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local essence = Instance.new("StringValue")
	essence.Name = "Essence"
	essence.Parent = folder
	local ascensions = Instance.new("IntValue")
	ascensions.Name = "Ascensions"
	ascensions.Parent = folder
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = folder
	local profile: Profile = {
		data = data,
		stats = stats,
		dirty = true,
		closing = false,
		sentAt = -math.huge,
		playTimeAt = now,
		auraSentAt = -math.huge,
		essenceDisplay = essence,
		ascensionsDisplay = ascensions,
		rebirthsDisplay = rebirths,
		leaderstats = folder,
		offlineAward = award,
	}
	profiles[player] = profile
	mirror(player, profile)
	mirrorAuraPower(player, profile, now)
	folder.Parent = player
	if requestedAt[player] then
		snapshot(player, profile, now)
	end
	StateService.loaded:Fire(player)
end

local function detach(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.closing = true
	accruePlayTime(profile, os.clock())
	StateService.removing:Fire(player)
	profiles[player] = nil
	requestedAt[player] = nil
	profile.leaderstats:Destroy()
end

function StateService.get(player: Player): Types.ProfileData?
	local profile = profiles[player]
	return if profile then profile.data else nil
end

function StateService.getStats(player: Player): Types.DerivedStats?
	local profile = profiles[player]
	return if profile then profile.stats else nil
end

function StateService.mutate(player: Player, fn: (Types.ProfileData) -> ())
	local profile = profiles[player]
	if not profile or profile.closing then
		return
	end
	-- Callers complete their transaction synchronously before anything is replicated.
	accruePlayTime(profile, os.clock())
	fn(profile.data)
	profile.stats = Stats.compute(profile.data)
	profile.dirty = true
	mirror(player, profile)
	StateService.statsChanged:Fire(player, profile.stats)
	StateService.changed:Fire(player)
end

function StateService.resolveOfflineEssence(player: Player, multiplier: number)
	local profile = profiles[player]
	local pending = if profile then profile.data.offlineEssencePending else nil
	if not profile or profile.closing or not pending then
		return
	end
	local bonus = BigNum.mulNum(pending, multiplier - 1)
	if bonus.m > 0 then
		profile.offlineAward = BigNum.add(profile.offlineAward or ZERO, bonus)
	end
	StateService.mutate(player, function(data)
		data.offlineEssencePending = nil
		if bonus.m > 0 then
			applyCurrency(data, ESSENCE, bonus)
		end
	end)
end

function StateService.addCurrency(player: Player, currency: Types.CurrencyId, amount: Types.BigNum)
	if amount.m ~= 0 then
		StateService.mutate(player, function(data)
			applyCurrency(data, currency, amount)
		end)
	end
end

function StateService.canAfford(
	player: Player,
	currency: Types.CurrencyId,
	amount: Types.BigNum
): boolean
	local profile = profiles[player]
	return profile ~= nil
		and not profile.closing
		and amount.m >= 0
		and BigNum.gte(profile.data.currencies[currency], amount)
end

local function requestSnapshot(player: Player, ...: unknown)
	local now = os.clock()
	local last = requestedAt[player]
	if
		select("#", ...) ~= 0
		or player.Parent ~= Players
		or (last and now - last < REQUEST_INTERVAL)
	then
		return
	end
	requestedAt[player] = now
	local profile = profiles[player]
	if profile and not profile.closing then
		snapshot(player, profile, now)
	end
end

function StateService.init()
	local DataService = require(script.Parent.DataService)
	DataService.bindLifecycle(attach, detach)
	Net.setupServer()
	table.insert(connections, Net.event("RequestSnapshot").OnServerEvent:Connect(requestSnapshot))
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			requestedAt[player] = nil
		end)
	)
	game:BindToClose(function()
		stopped = true
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
end

function StateService.start()
	while not stopped do
		task.wait(SNAPSHOT_INTERVAL)
		local now = os.clock()
		for player, profile in profiles do
			if not profile.closing and player.Parent == Players then
				accruePlayTime(profile, now)
				mirrorAuraPower(player, profile, now)
				if profile.dirty and now - profile.sentAt >= SNAPSHOT_INTERVAL then
					snapshot(player, profile, now)
				end
			end
		end
	end
end

return StateService
