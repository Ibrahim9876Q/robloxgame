--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)

type Action = "BuyUpgrade" | "Ascend" | "Transcend" | "UnlockZone" | "SetSetting"
type Bucket = { tokens: number, at: number }
type NoticeKind = "info" | "success" | "error" | "rare"

local ESSENCE: Types.CurrencyId = "essence"
local SHARDS: Types.CurrencyId = "shards"
local AETHER: Types.CurrencyId = "aether"
local ENERGY: Types.CurrencyId = "energy"
local RESET_ON_TRANSCEND: { [Types.UpgradeBoardId]: boolean } = {
	essence = true,
	ascension = true,
	energy = true,
}
local KEPT_SPAWN_UPGRADES: { [string]: boolean } = { ess_spawn = true, ess_bulk = true }
local LIMITS: { [Action]: { rate: number, burst: number } } = {
	BuyUpgrade = { rate = 8, burst = 5 },
	Ascend = { rate = 2, burst = 2 },
	Transcend = { rate = 2, burst = 2 },
	UnlockZone = { rate = 3, burst = 2 },
	SetSetting = { rate = 6, burst = 4 },
}

local upgrades: { [string]: Types.UpgradeDef } = {}
for _, upgrade in Config.Upgrades do
	upgrades[upgrade.id] = upgrade
end
local zones: { [string]: Types.ZoneDef } = {}
for _, zone in Config.Zones do
	zones[zone.id] = zone
end
local currencyNames: { [Types.CurrencyId]: string } = {}
for _, currency in Config.Currencies do
	currencyNames[currency.id] = currency.name
end

local EconomyService = {}
local buckets: { [Player]: { [Action]: Bucket } } = {}
local connections: { RBXScriptConnection } = {}
local offlineConnection: Signal.Connection? = nil
local stopped = false

local function allow(player: Player, action: Action): boolean
	if player.Parent ~= Players then
		return false
	end
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local limit = LIMITS[action]
	local bucket = playerBuckets[action]
	local now = os.clock()
	if not bucket then
		bucket = { tokens = limit.burst, at = now }
		playerBuckets[action] = bucket
	end
	bucket.tokens = math.min(limit.burst, bucket.tokens + (now - bucket.at) * limit.rate)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function notify(player: Player, text: string, kind: NoticeKind, color: Color3?)
	Net.event("Notify"):FireClient(player, { text = text, kind = kind, color = color })
end

local function bind()
	local StateService = require(script.Parent.StateService)

	local function buyUpgrade(player: Player, id: unknown, amount: unknown, ...: unknown)
		if
			not allow(player, "BuyUpgrade")
			or type(id) ~= "string"
			or (amount ~= "one" and amount ~= "max")
			or select("#", ...) ~= 0
		then
			return
		end
		local def = upgrades[id]
		local data = StateService.get(player)
		if not def or not data then
			return
		end
		local level = data.upgrades[id] or 0
		if level >= def.maxLevel then
			return
		end
		local levels, cost = 1, Formulas.upgradeCost(def, level)
		if amount == "max" then
			levels, cost = Formulas.maxAffordable(def, level, data.currencies[def.currency])
		end
		if levels <= 0 or not StateService.canAfford(player, def.currency, cost) then
			notify(
				player,
				`You need more {currencyNames[def.currency]} to buy {def.name}.`,
				"error"
			)
			return
		end

		local newLevel = level + levels
		StateService.mutate(player, function(profile)
			profile.currencies[def.currency] = BigNum.sub(profile.currencies[def.currency], cost)
			profile.upgrades[id] = newLevel
		end)
		Net.event("UpgradeBought")
			:FireClient(player, { id = id, levels = levels, newLevel = newLevel })
		notify(player, `{def.name} reached level {newLevel}.`, "success")
	end

	local function ascend(player: Player, automatic: boolean)
		local data = StateService.get(player)
		local stats = StateService.getStats(player)
		if not data or not stats then
			return
		end
		if automatic and not (stats.autoAscendUnlocked and data.settings.autoAscend) then
			return
		end
		if not stats.canAscend then
			if not automatic then
				notify(
					player,
					`Earn {BigNum.format(stats.ascendRequirement)} Essence this Ascension.`,
					"error"
				)
			end
			return
		end

		local ascensions = data.ascensions + 1
		StateService.mutate(player, function(profile)
			profile.currencies[SHARDS] = BigNum.add(profile.currencies[SHARDS], stats.shardGain)
			profile.currencies[ESSENCE] = BigNum.zero()
			profile.essenceThisAscension = BigNum.zero()
			profile.ascensions = ascensions
			if not stats.keepEssenceUpgrades then
				for _, def in Config.Upgrades do
					if
						def.board == "essence"
						and not (stats.keepSpawnUpgrades and KEPT_SPAWN_UPGRADES[def.id])
					then
						profile.upgrades[def.id] = nil
					end
				end
			end
		end)
		local tier = Formulas.essenceTier(ascensions)
		StateService.progressReset:Fire(player, "ascend")
		Net.event("Ascended")
			:FireClient(player, { ascensions = ascensions, tier = tier, shards = stats.shardGain })
		notify(
			player,
			`Ascension {ascensions} · +{BigNum.format(stats.shardGain)} Shards`,
			"success",
			Config.EssenceTiers[tier].accent
		)
	end

	local function transcend(player: Player, ...: unknown)
		if not allow(player, "Transcend") or select("#", ...) ~= 0 then
			return
		end
		local data = StateService.get(player)
		local stats = StateService.getStats(player)
		if not data or not stats then
			return
		end
		if not stats.canTranscend then
			notify(
				player,
				`Reach {Config.TRANSCEND_MIN_ASCENSIONS} Ascensions and earn {BigNum.format(
					Config.TRANSCEND_ESSENCE_REQUIREMENT
				)} Essence this Ascension.`,
				"error"
			)
			return
		end
		if not data.zones.rift then
			notify(player, "Unlock the Rift to Transcend.", "error")
			return
		end

		local transcendences = data.transcendences + 1
		StateService.mutate(player, function(profile)
			profile.currencies[AETHER] = BigNum.add(profile.currencies[AETHER], stats.aetherGain)
			profile.currencies[ESSENCE] = BigNum.zero()
			profile.currencies[SHARDS] = BigNum.zero()
			profile.currencies[ENERGY] = BigNum.zero()
			profile.essenceThisAscension = BigNum.zero()
			profile.ascensions = 0
			profile.transcendences = transcendences
			for _, def in Config.Upgrades do
				if RESET_ON_TRANSCEND[def.board] then
					profile.upgrades[def.id] = nil
				end
			end
		end)
		StateService.progressReset:Fire(player, "transcend")
		Net.event("Transcended")
			:FireClient(player, { transcendences = transcendences, aether = stats.aetherGain })
		notify(
			player,
			`Transcendence {transcendences} · +{BigNum.format(stats.aetherGain)} Aether`,
			"rare",
			zones.rift.accent
		)
	end

	local function unlockZone(player: Player, id: unknown, ...: unknown)
		if not allow(player, "UnlockZone") or type(id) ~= "string" or select("#", ...) ~= 0 then
			return
		end
		local def = zones[id]
		local data = StateService.get(player)
		if not def or not data or data.zones[id] then
			return
		end
		if data.ascensions < def.ascensionsRequired then
			notify(player, `{def.name} requires {def.ascensionsRequired} Ascensions.`, "error")
			return
		end
		local cost = BigNum.new(def.cost)
		if not StateService.canAfford(player, def.currency, cost) then
			notify(player, `You cannot afford to unlock {def.name} yet.`, "error")
			return
		end
		StateService.mutate(player, function(profile)
			profile.currencies[def.currency] = BigNum.sub(profile.currencies[def.currency], cost)
			profile.zones[id] = true
		end)
		Net.event("ZoneUnlocked"):FireClient(player, id)
		notify(player, `{def.name} unlocked.`, "success", def.accent)
	end

	local function setSetting(player: Player, key: unknown, value: unknown, ...: unknown)
		if not allow(player, "SetSetting") or type(value) ~= "boolean" or select("#", ...) ~= 0 then
			return
		end
		if
			key ~= "autoRoll"
			and key ~= "reducedEffects"
			and key ~= "hideOtherAuras"
			and key ~= "autoAscend"
		then
			return
		end
		local data = StateService.get(player)
		if not data or data.settings[key] == value then
			return
		end
		if key == "autoAscend" and value then
			local stats = StateService.getStats(player)
			if not stats or not stats.autoAscendUnlocked then
				notify(player, "Buy Endless Ascent to enable Auto Ascend.", "error")
				return
			end
		end
		StateService.mutate(player, function(profile)
			profile.settings[key] = value
		end)
	end

	table.insert(connections, Net.event("BuyUpgrade").OnServerEvent:Connect(buyUpgrade))
	table.insert(
		connections,
		Net.event("Ascend").OnServerEvent:Connect(function(player, ...: unknown)
			if allow(player, "Ascend") and select("#", ...) == 0 then
				ascend(player, false)
			end
		end)
	)
	table.insert(connections, Net.event("Transcend").OnServerEvent:Connect(transcend))
	table.insert(connections, Net.event("UnlockZone").OnServerEvent:Connect(unlockZone))
	table.insert(connections, Net.event("SetSetting").OnServerEvent:Connect(setSetting))
	offlineConnection = StateService.offlineEarned:Connect(function(player, amount)
		notify(player, `While you were away · +{BigNum.format(amount)} Essence`, "info")
	end)
	return ascend
end

local runAscend: ((Player, boolean) -> ())? = nil

function EconomyService.init()
	Net.setupServer()
	runAscend = bind()
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			buckets[player] = nil
		end)
	)
	game:BindToClose(function()
		stopped = true
		for _, connection in connections do
			connection:Disconnect()
		end
		if offlineConnection then
			offlineConnection:Disconnect()
		end
	end)
end

function EconomyService.start()
	local ascend = assert(runAscend, "EconomyService must be initialized before starting")
	while not stopped do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			ascend(player, true)
		end
	end
end

return EconomyService
