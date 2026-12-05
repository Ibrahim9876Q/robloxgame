--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AscensionTree = require(Shared.Config.AscensionTree)
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local ProfileSchema = require(Shared.ProfileSchema)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)

type Action = "BuyUpgrade" | "Ascend" | "Transcend" | "SetSetting"
type Bucket = { tokens: number, at: number }
type NoticeKind = "info" | "success" | "error" | "rare"

local LIMITS: { [Action]: { rate: number, burst: number } } = {
	BuyUpgrade = { rate = 8, burst = 5 },
	Ascend = { rate = 2, burst = 2 },
	Transcend = { rate = 2, burst = 2 },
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
		local bought = false
		StateService.mutate(player, function(profile)
			profile.currencies[def.currency] = BigNum.sub(profile.currencies[def.currency], cost)
			profile.upgrades[id] = newLevel
			bought = true
		end)
		if bought then
			Net.event("UpgradeBought")
				:FireClient(
					player,
					{ id = id, levels = levels, newLevel = newLevel, amount = amount }
				)
			notify(player, `{def.name} reached level {newLevel}.`, "success")
		end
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

		local result: Types.AscensionResult? = nil
		StateService.mutate(player, function(profile)
			local keptBoards: { [Types.UpgradeBoardId]: boolean } = {}
			for id in profile.ascensionTree do
				local node = AscensionTree.byId[id]
				local effect = node and node.effect
				if effect and effect.kind == "keepBoard" then
					keptBoards[effect.board] = true
				end
			end
			local keptLevels: { [string]: number } = {}
			for _, upgrade in Config.Upgrades do
				if
					keptBoards[upgrade.board]
					and Config.Rebirth.ascension.reset.upgradeBoards[upgrade.board]
				then
					keptLevels[upgrade.id] = profile.upgrades[upgrade.id]
				end
			end
			result = Formulas.applyAscension(profile, stats)
			for id, level in keptLevels do
				profile.upgrades[id] = level
			end
		end)
		if result then
			StateService.progressReset:Fire(player, "ascend")
			Net.event("Ascended"):FireClient(player, result)
			notify(
				player,
				`Ascension {result.ascensions} · x{BigNum.format(result.multiplier)} permanent Essence`,
				"success",
				Config.EssenceTiers[result.tier].accent
			)
		end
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
					Formulas.transcendRequirement(data.transcendences)
				)} Essence this Ascension.`,
				"error"
			)
			return
		end
		if not data.zones.rift then
			notify(player, "Unlock the Rift to Transcend.", "error")
			return
		end

		local complete = false
		StateService.mutate(player, function(profile)
			Formulas.applyTranscendence(profile, stats.aetherGain)
			complete = true
		end)
		if not complete then
			return
		end
		StateService.progressReset:Fire(player, "transcend")
		Net.event("Transcended")
			:FireClient(player, { transcendences = data.transcendences, aether = stats.aetherGain })
		notify(
			player,
			`Transcendence {data.transcendences} · +{BigNum.format(stats.aetherGain)} Aether`,
			"rare",
			zones.rift.accent
		)
	end

	local function setSetting(player: Player, key: unknown, value: unknown, ...: unknown)
		if not allow(player, "SetSetting") or select("#", ...) ~= 0 then
			return
		end
		local data = StateService.get(player)
		if not data then
			return
		end
		if key == "screenShakeIntensity" then
			local strength = ProfileSchema.normalizeShakeIntensity(value)
			if strength ~= nil and strength ~= data.settings.screenShakeIntensity then
				StateService.mutate(player, function(profile)
					profile.settings.screenShakeIntensity = strength
				end)
			end
			return
		end
		if
			type(value) ~= "boolean"
			or (
				key ~= "autoRoll"
				and key ~= "reducedEffects"
				and key ~= "hideOtherAuras"
				and key ~= "autoAscend"
				and key ~= "screenShake"
			)
		then
			return
		end
		if data.settings[key] == value then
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
