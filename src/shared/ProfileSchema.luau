--!strict
-- Pure profile construction, migration and save snapshots. The DataStore lease stays in DataService.
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Achievements = require(script.Parent.Config.Achievements)
local Formulas = require(script.Parent.Formulas)
local ScreenShake = require(script.Parent.Config.ScreenShake)
local Shop = require(script.Parent.Config.Shop)
local ReceiptHistory = require(script.Parent.ReceiptHistory)
local TitleRanks = require(script.Parent.TitleRanks)
local Types = require(script.Parent.Types)

type Record = { [string]: unknown }

local MAX_SAFE_INTEGER = 2 ^ 53 - 1
local ProfileSchema = { VERSION = 9 }

function ProfileSchema.new(timestamp: number): Types.ProfileData
	local data: Types.PlayerData = {
		schemaVersion = ProfileSchema.VERSION,
		currencies = {
			essence = BigNum.zero(),
			shards = BigNum.zero(),
			energy = BigNum.zero(),
			runeDust = BigNum.zero(),
			aether = BigNum.zero(),
			stardust = BigNum.zero(),
			moonstone = BigNum.zero(),
			nebulaGas = BigNum.zero(),
			cometShards = BigNum.zero(),
			solarFlux = BigNum.zero(),
			voidMatter = BigNum.zero(),
			starlight = BigNum.zero(),
			quasarCores = BigNum.zero(),
		},
		essenceThisAscension = BigNum.zero(),
		essenceLifetime = BigNum.zero(),
		upgrades = {},
		ascensions = 0,
		transcendences = 0,
		rebirths = 0,
		rebirthsLifetime = 0,
		zones = { pale_hollow = true },
		runes = {},
		runesOpenedTotal = 0,
		titles = {},
		titleRolls = 0,
		settings = {
			autoRoll = false,
			reducedEffects = false,
			hideOtherAuras = false,
			autoAscend = false,
			screenShake = ScreenShake.defaultEnabled,
			screenShakeIntensity = ScreenShake.defaultIntensity,
		},
		lastOnline = timestamp,
		playTime = 0,
		trees = {},
		ascensionTree = {},
		galaxy = { stage = 1, level = 0, xp = BigNum.zero() },
		classId = "wanderer",
		classes = { wanderer = true },
		counters = { [Shop.TOKEN_PLAYTIME_COUNTER] = 0 },
		runeAltars = {},
		bestTitleRank = 0,
		tokens = 0,
		tokenTick = 0,
		achievements = {},
		pinnedCurrencies = {},
	}
	local profile = data :: Types.ProfileData
	profile.purchases = {}
	profile.robuxSpent = 0
	return profile
end

function ProfileSchema.isWhole(value: unknown): boolean
	return type(value) == "number"
		and value >= 0
		and value <= MAX_SAFE_INTEGER
		and value == math.floor(value)
end

function ProfileSchema.normalizeShakeIntensity(value: unknown): number?
	if type(value) == "number" and math.abs(value) < math.huge then
		return math.clamp(value, 0, 1)
	end
	return nil
end

local function isCurrency(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local m, e = (value :: Record).m, (value :: Record).e
	return type(m) == "number"
		and type(e) == "number"
		and math.abs(e) < math.huge
		and e == math.floor(e)
		and ((m == 0 and e == 0) or (m >= 1 and m < 10))
end

local function isMap(value: unknown, validValue: (unknown) -> boolean): boolean
	if type(value) ~= "table" then
		return false
	end
	for key, item in value :: { [unknown]: unknown } do
		if type(key) ~= "string" or not validValue(item) then
			return false
		end
	end
	return true
end

local function isBoolean(value: unknown): boolean
	return type(value) == "boolean"
end

local function isPurchased(value: unknown): boolean
	return value == true
end

local function refundLegacyTrees(
	trees: { [string]: number },
	currencies: Record
): { [string]: number }
	local remaining = table.clone(trees)
	for _, node in Config.Trees do
		local level = trees[node.id]
		if level then
			for priorLevel = 0, math.min(level, node.maxLevel) - 1 do
				for _, price in Formulas.treeNodeCost(node, priorLevel) do
					currencies[price.currency] =
						BigNum.add(currencies[price.currency] :: Types.BigNum, price.amount)
				end
			end
			remaining[node.id] = nil
		end
	end
	return remaining
end

local function repairCurrencies(value: unknown): Record?
	if value ~= nil and type(value) ~= "table" then
		return nil
	end
	local currencies: Record = if value == nil then {} else table.clone(value :: Record)
	for _, def in Config.Currencies do
		local balance = currencies[def.id]
		if balance == nil then
			currencies[def.id] = BigNum.zero()
		elseif not isCurrency(balance) then
			return nil
		end
	end
	return currencies
end

local function repairGalaxy(value: unknown): Record?
	if value ~= nil and type(value) ~= "table" then
		return nil
	end
	local galaxy: Record = if value == nil then {} else table.clone(value :: Record)
	local stage = if galaxy.stage == nil then 1 else galaxy.stage
	local level = if galaxy.level == nil then 0 else galaxy.level
	if type(stage) ~= "number" or type(level) ~= "number" then
		return nil
	end
	if not (math.abs(stage) < math.huge and math.abs(level) < math.huge) then
		return nil
	end
	stage = math.clamp(math.floor(stage), 1, #Config.Space.GALAXY_STAGES)
	galaxy.stage = stage
	galaxy.level = math.clamp(math.floor(level), 0, Config.Space.GALAXY_STAGES[stage].maxLevel)
	if galaxy.xp == nil then
		galaxy.xp = BigNum.zero()
	elseif not isCurrency(galaxy.xp) then
		return nil
	end
	return galaxy
end

local function validCounters(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	for key, count in value :: { [unknown]: unknown } do
		if type(key) ~= "string" then
			return false
		end
		if string.match(key, "^voidFed_%w+$") then
			-- Void feed totals are finite log values. Activity counters remain whole counts.
			if type(count) ~= "number" or not (count >= 0 and count < math.huge) then
				return false
			end
		elseif not ProfileSchema.isWhole(count) then
			return false
		end
	end
	return true
end

local classes: { [string]: boolean } = {}
for _, class in Config.Classes do
	classes[class.id] = true
end

local function repairProgressNumber(value: unknown): number
	if type(value) == "number" and value == value and math.abs(value) < math.huge then
		return math.clamp(value, 0, MAX_SAFE_INTEGER)
	end
	return 0
end

local function repairRuneAltars(value: unknown): { [string]: { opened: number, seconds: number } }
	local altars = {}
	if type(value) == "table" then
		for _, def in Config.RuneAltars do
			local progress = (value :: Record)[def.id]
			if type(progress) == "table" then
				local entry = progress :: Record
				altars[def.id] = {
					opened = math.floor(repairProgressNumber(entry.opened)),
					seconds = repairProgressNumber(entry.seconds),
				}
			end
		end
	end
	return altars
end

local function repairShop(data: Record, counters: { [string]: number }, version: number)
	local playTime = data.playTime :: number
	data.tokens = math.floor(repairProgressNumber(data.tokens))
	data.robuxSpent = math.floor(repairProgressNumber(data.robuxSpent))
	data.tokenTick = math.floor(repairProgressNumber(data.tokenTick))
	-- The grant timestamp is for display. The checkpoint uses cumulative play
	-- seconds so partial intervals survive rejoins without counting offline time.
	counters[Shop.TOKEN_PLAYTIME_COUNTER] =
		math.min(playTime, counters[Shop.TOKEN_PLAYTIME_COUNTER] or playTime)
	data.purchases = ReceiptHistory.migrate(data.purchases)
	if not isCurrency(data.offlineEssencePending) then
		data.offlineEssencePending = nil
	end
	local paidCounter = Shop.LuckSurge.paidSecondsCounter
	if version == 4 and paidCounter then
		local legacyCounter = Shop.LuckSurge.counter
		local remainder = (counters[legacyCounter] or 0) - (data.lastOnline :: number)
		if remainder > 0 then
			-- V4 did not distinguish paid from token Luck Surge time.
			counters[paidCounter] = remainder
		end
		counters[legacyCounter] = nil
	end

	local achievements: { [string]: number } = {}
	local levels = data.achievements
	if type(levels) == "table" then
		for id, value in levels :: { [unknown]: unknown } do
			if
				type(id) == "string"
				and type(value) == "number"
				and value >= 0
				and value < math.huge
			then
				local level = math.floor(repairProgressNumber(value))
				for _, def in Achievements.Definitions do
					if def.id == id then
						level = math.min(Achievements.maxLevel(def), level)
						break
					end
				end
				achievements[id] = level
			end
		end
	end
	data.achievements = achievements

	local pinned: { [string]: boolean } = {}
	local savedPins = data.pinnedCurrencies
	if type(savedPins) == "table" then
		for id, pin in savedPins :: { [unknown]: unknown } do
			if type(id) == "string" and type(pin) == "boolean" then
				pinned[id] = pin
			end
		end
	end
	data.pinnedCurrencies = pinned
end

function ProfileSchema.migrate(raw: unknown): Types.ProfileData?
	if type(raw) ~= "table" then
		return nil
	end
	local source = raw :: Record
	local version = source.schemaVersion
	if
		type(version) ~= "number"
		or not ProfileSchema.isWhole(version)
		or version < 1
		or version > ProfileSchema.VERSION
	then
		return nil
	end

	-- V1 needs the Phase 8 defaults. V1 and V2 have no history of openings by altar.
	local data = table.clone(source)
	data.schemaVersion = ProfileSchema.VERSION
	if version < 7 then
		data.rebirths = 0
		data.rebirthsLifetime = 0
	end
	local rebirths, rebirthsLifetime = data.rebirths, data.rebirthsLifetime
	if
		type(rebirths) ~= "number"
		or type(rebirthsLifetime) ~= "number"
		or not ProfileSchema.isWhole(rebirths)
		or not ProfileSchema.isWhole(rebirthsLifetime)
		or rebirthsLifetime < rebirths
	then
		return nil
	end
	local currencies = repairCurrencies(data.currencies)
	local galaxy = repairGalaxy(data.galaxy)
	local settings = data.settings
	local rawClasses = data.classes
	if
		not currencies
		or not galaxy
		or type(settings) ~= "table"
		or (rawClasses ~= nil and type(rawClasses) ~= "table")
	then
		return nil
	end
	if version == 7 and rebirths > 0 then
		-- The Shard balance and purchased levels already use their Rebirth IDs.
		-- Credit active legacy Rebirths once for their retired run multiplier.
		currencies.shards = BigNum.add(
			currencies.shards :: Types.BigNum,
			BigNum.new(rebirths * Config.Rebirth.legacyActiveRebirthPoints)
		)
	end
	local trees = if data.trees == nil then {} else data.trees
	local ascensionTree = if data.ascensionTree == nil then {} else data.ascensionTree
	local counters = if data.counters == nil then {} else data.counters
	local unlocked: Record = if rawClasses == nil then {} else table.clone(rawClasses :: Record)
	unlocked.wanderer = true
	local options = settings :: Record
	local equipped = data.equippedTitle
	if
		not isBoolean(options.autoRoll)
		or not isBoolean(options.autoAscend)
		or not isBoolean(options.reducedEffects)
		or not isBoolean(options.hideOtherAuras)
		or (equipped ~= nil and type(equipped) ~= "string")
		or not ProfileSchema.isWhole(data.ascensions)
		or not ProfileSchema.isWhole(data.transcendences)
		or not ProfileSchema.isWhole(data.runesOpenedTotal)
		or not ProfileSchema.isWhole(data.titleRolls)
		or not ProfileSchema.isWhole(data.lastOnline)
		or not ProfileSchema.isWhole(data.playTime)
		or not isCurrency(data.essenceThisAscension)
		or not isCurrency(data.essenceLifetime)
		or not isMap(data.upgrades, ProfileSchema.isWhole)
		or not isMap(data.runes, ProfileSchema.isWhole)
		or not isMap(data.titles, ProfileSchema.isWhole)
		or not isMap(data.zones, isBoolean)
		or not isMap(trees, ProfileSchema.isWhole)
		or not isMap(ascensionTree, isPurchased)
		or not isMap(unlocked, isBoolean)
		or not validCounters(counters)
	then
		return nil
	end
	local selected = data.classId
	data.classId = if type(selected) == "string"
			and classes[selected]
			and unlocked[selected] == true
		then selected
		else "wanderer"
	data.classes = unlocked
	data.currencies = currencies
	data.galaxy = galaxy
	data.trees = if version < 9
		then refundLegacyTrees(trees :: { [string]: number }, currencies)
		else trees
	data.ascensionTree = table.clone(ascensionTree :: { [string]: true })
	local repairedSettings = table.clone(options)
	local shakeEnabled = options.screenShake
	repairedSettings.screenShake = if type(shakeEnabled) == "boolean"
		then shakeEnabled
		else ScreenShake.defaultEnabled
	repairedSettings.screenShakeIntensity = ProfileSchema.normalizeShakeIntensity(
		options.screenShakeIntensity
	) or ScreenShake.defaultIntensity
	data.settings = repairedSettings
	local repairedCounters = table.clone(counters :: { [string]: number })
	data.counters = repairedCounters
	local titles = (data.titles :: unknown) :: { [string]: number }
	local savedRank = source.bestTitleRank
	local hasRuneProgress = version >= 3
	local validRank = if hasRuneProgress
			and type(savedRank) == "number"
			and ProfileSchema.isWhole(savedRank)
			and (savedRank == 0 or TitleRanks.at(savedRank) ~= nil)
		then savedRank
		else 0
	data.bestTitleRank = math.max(validRank, TitleRanks.bestOwned(titles))
	data.runeAltars = if hasRuneProgress then repairRuneAltars(source.runeAltars) else {}
	repairShop(data, repairedCounters, version)
	return (data :: unknown) :: Types.ProfileData
end

function ProfileSchema.clientData(data: Types.ProfileData): Types.PlayerData
	local copy = (table.clone(data) :: unknown) :: Record
	copy.purchases = nil
	copy.robuxSpent = nil
	copy.offlineEssencePending = nil
	return (copy :: unknown) :: Types.PlayerData
end

function ProfileSchema.snapshot(data: Types.ProfileData, timestamp: number): Types.ProfileData
	local copy = table.clone(data)
	copy.currencies = table.clone(data.currencies)
	for _, def in Config.Currencies do
		copy.currencies[def.id] = table.clone(data.currencies[def.id])
	end
	copy.essenceThisAscension = table.clone(data.essenceThisAscension)
	copy.essenceLifetime = table.clone(data.essenceLifetime)
	copy.upgrades = table.clone(data.upgrades)
	copy.zones = table.clone(data.zones)
	copy.runes = table.clone(data.runes)
	copy.runeAltars = {}
	for id, progress in data.runeAltars do
		copy.runeAltars[id] = table.clone(progress)
	end
	copy.titles = table.clone(data.titles)
	copy.settings = table.clone(data.settings)
	copy.trees = table.clone(data.trees)
	copy.ascensionTree = table.clone(data.ascensionTree)
	copy.galaxy = table.clone(data.galaxy)
	copy.galaxy.xp = table.clone(data.galaxy.xp)
	copy.classes = table.clone(data.classes)
	copy.counters = table.clone(data.counters)
	copy.purchases = table.clone(data.purchases)
	copy.offlineEssencePending = if data.offlineEssencePending
		then table.clone(data.offlineEssencePending)
		else nil
	copy.achievements = table.clone(data.achievements)
	copy.pinnedCurrencies = table.clone(data.pinnedCurrencies)
	copy.lastOnline = timestamp
	return copy
end

return ProfileSchema
