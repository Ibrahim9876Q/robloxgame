--!strict
-- Pure profile construction, migration and save snapshots. The DataStore lease stays in DataService.
local BigNum = require(script.Parent.Util.BigNum)
local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

type Record = { [string]: unknown }

local MAX_SAFE_INTEGER = 2 ^ 53 - 1
local ProfileSchema = {}

function ProfileSchema.new(timestamp: number): Types.PlayerData
	return {
		schemaVersion = Config.SCHEMA_VERSION,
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
		},
		lastOnline = timestamp,
		playTime = 0,
		trees = {},
		galaxy = { stage = 1, level = 0, xp = BigNum.zero() },
		classId = "wanderer",
		classes = { wanderer = true },
		counters = {},
	}
end

local SPACE_CURRENCIES: { Types.CurrencyId } = {
	"stardust",
	"moonstone",
	"nebulaGas",
	"cometShards",
	"solarFlux",
	"voidMatter",
	"starlight",
	"quasarCores",
}

local MIGRATIONS: { [number]: (Record) -> Record } = {
	[1] = function(data)
		if type(data.currencies) == "table" then
			local currencies = table.clone(data.currencies :: Record)
			for _, id in SPACE_CURRENCIES do
				if currencies[id] == nil then
					currencies[id] = BigNum.zero()
				end
			end
			data.currencies = currencies
		end
		local defaults: Record = {
			trees = {},
			galaxy = { stage = 1, level = 0, xp = BigNum.zero() },
			classId = "wanderer",
			classes = { wanderer = true },
			counters = {},
		}
		for key, value in defaults do
			if data[key] == nil then
				data[key] = value
			end
		end
		return data
	end,
}

function ProfileSchema.isWhole(value: unknown): boolean
	return type(value) == "number"
		and value >= 0
		and value <= MAX_SAFE_INTEGER
		and value == math.floor(value)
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

local function validGalaxy(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local galaxy = value :: Record
	local stage, level = galaxy.stage, galaxy.level
	if type(stage) ~= "number" or type(level) ~= "number" then
		return false
	end
	return stage >= 1
		and stage <= #Config.Space.GALAXY_STAGES
		and stage == math.floor(stage)
		and ProfileSchema.isWhole(level)
		and level <= Config.Space.GALAXY_STAGES[stage].maxLevel
		and isCurrency(galaxy.xp)
end

local classes: { [string]: boolean } = {}
for _, class in Config.Classes do
	classes[class.id] = true
end

function ProfileSchema.migrate(raw: unknown): Types.PlayerData?
	if type(raw) ~= "table" then
		return nil
	end
	local data = raw :: Record
	local version = data.schemaVersion
	if
		type(version) ~= "number"
		or not ProfileSchema.isWhole(version)
		or version > Config.SCHEMA_VERSION
	then
		return nil
	end
	while version < Config.SCHEMA_VERSION do
		local step = MIGRATIONS[version]
		if not step then
			return nil
		end
		data = step(table.clone(data))
		version += 1
		data.schemaVersion = version
	end

	local currencies, settings = data.currencies, data.settings
	if type(currencies) ~= "table" or type(settings) ~= "table" then
		return nil
	end
	for _, def in Config.Currencies do
		if not isCurrency((currencies :: Record)[def.id]) then
			return nil
		end
	end
	local classId = data.classId
	if type(classId) ~= "string" or not classes[classId] or type(data.classes) ~= "table" then
		return nil
	end
	local unlocked = data.classes :: Record
	if unlocked.wanderer ~= true or unlocked[classId] ~= true then
		return nil
	end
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
		or not isMap(data.trees, ProfileSchema.isWhole)
		or not validGalaxy(data.galaxy)
		or not isMap(data.classes, isBoolean)
		or not isMap(data.counters, ProfileSchema.isWhole)
	then
		return nil
	end
	return (data :: unknown) :: Types.PlayerData
end

function ProfileSchema.snapshot(data: Types.PlayerData, timestamp: number): Types.PlayerData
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
	copy.titles = table.clone(data.titles)
	copy.settings = table.clone(data.settings)
	copy.trees = table.clone(data.trees)
	copy.galaxy = table.clone(data.galaxy)
	copy.galaxy.xp = table.clone(data.galaxy.xp)
	copy.classes = table.clone(data.classes)
	copy.counters = table.clone(data.counters)
	copy.lastOnline = timestamp
	return copy
end

return ProfileSchema
