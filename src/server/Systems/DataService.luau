--!strict
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Types = require(Shared.Types)

type Record = { [string]: unknown }
type Lock = { jobId: string, token: string, timestamp: number }
type Stored = { data: Types.PlayerData, lock: Lock? }
type Session = {
	player: Player,
	token: string,
	data: Types.PlayerData?,
	attached: boolean,
	memoryOnly: boolean,
	busy: boolean,
	closing: boolean,
	endedAt: number?,
	leaseAt: number?,
	saveAt: number,
}
type Lifecycle = { loaded: (Player, Types.PlayerData) -> (), removing: (Player) -> () }
type Transform = (unknown) -> (Stored?, string?)

local STORE_NAME = "EssenceIncremental_v1"
local LOCK_TIMEOUT = 30 * 60
local SHUTDOWN_TIMEOUT = 25
local ATTEMPTS = 5
local MAX_SAFE_INTEGER = 2 ^ 53 - 1
local JOB_ID = game.JobId
local STUDIO = RunService:IsStudio()
local MIGRATIONS: { [number]: (Record) -> Record } = {}

local DataService = {}
local sessions: { [number]: Session } = {}
local memoryProfiles: { [number]: Types.PlayerData } = {}
local connections: { RBXScriptConnection } = {}
local lifecycle: Lifecycle? = nil
local store: GlobalDataStore? = nil
local studioMemoryOnly = false
local shuttingDown = false

local function defaultProfile(): Types.PlayerData
	return {
		schemaVersion = Config.SCHEMA_VERSION,
		currencies = {
			essence = BigNum.zero(),
			shards = BigNum.zero(),
			energy = BigNum.zero(),
			runeDust = BigNum.zero(),
			aether = BigNum.zero(),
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
		lastOnline = os.time(),
		playTime = 0,
	}
end

local function isWhole(value: unknown): boolean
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

local function migrate(raw: unknown): Types.PlayerData?
	if type(raw) ~= "table" then
		return nil
	end
	local data = raw :: Record
	local version = data.schemaVersion
	if type(version) ~= "number" or not isWhole(version) or version > Config.SCHEMA_VERSION then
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
	local options = settings :: Record
	local equipped = data.equippedTitle
	if
		not isBoolean(options.autoRoll)
		or not isBoolean(options.autoAscend)
		or not isBoolean(options.reducedEffects)
		or not isBoolean(options.hideOtherAuras)
		or (equipped ~= nil and type(equipped) ~= "string")
		or not isWhole(data.ascensions)
		or not isWhole(data.transcendences)
		or not isWhole(data.runesOpenedTotal)
		or not isWhole(data.titleRolls)
		or not isWhole(data.lastOnline)
		or not isWhole(data.playTime)
		or not isCurrency(data.essenceThisAscension)
		or not isCurrency(data.essenceLifetime)
		or not isMap(data.upgrades, isWhole)
		or not isMap(data.runes, isWhole)
		or not isMap(data.titles, isWhole)
		or not isMap(data.zones, isBoolean)
	then
		return nil
	end
	return (data :: unknown) :: Types.PlayerData
end

local function readLock(raw: unknown): Lock?
	if type(raw) ~= "table" then
		return nil
	end
	local lock = raw :: Record
	local jobId, token, timestamp = lock.jobId, lock.token, lock.timestamp
	if
		type(jobId) == "string"
		and type(token) == "string"
		and type(timestamp) == "number"
		and isWhole(timestamp)
	then
		return { jobId = jobId, token = token, timestamp = timestamp }
	end
	return nil
end

local function update(
	session: Session,
	transform: Transform,
	interruptible: boolean?
): (Stored?, string?)
	local userId = session.player.UserId
	local key = `player_{userId}`
	local reason: string? = nil
	for attempt = 1, ATTEMPTS do
		if interruptible and session.closing then
			return nil, "closing"
		end
		reason = nil
		local ok, result = pcall(function(): unknown
			local handle: GlobalDataStore = store or DataStoreService:GetDataStore(STORE_NAME)
			store = handle
			return (
				handle:UpdateAsync(key, function(raw: unknown, info: DataStoreKeyInfo?)
					local value, abort = transform(raw)
					reason = abort
					if not value then
						return nil
					end
					return value,
						if info then info:GetUserIds() else { userId },
						if info then info:GetMetadata() else nil
				end)
			)
		end)
		if ok then
			if result ~= nil then
				return result :: Stored, nil
			elseif reason ~= "locked" then
				return nil, reason
			end
		else
			local message = string.lower(tostring(result))
			if
				STUDIO
				and (
					string.find(message, "studioaccesstoapisnotallowed", 1, true)
					or string.find(message, "studio access to apis is not allowed", 1, true)
					or string.find(message, "access to api services is not enabled", 1, true)
				)
			then
				return nil, "studio access"
			end
			reason = "request failed"
			warn(`[DataService] {key} attempt {attempt}: {tostring(result)}`)
		end
		if attempt < ATTEMPTS then
			task.wait(2 ^ (attempt - 1) + math.random() * 0.25)
		end
	end
	return nil, reason
end

local function snapshot(data: Types.PlayerData, timestamp: number): Types.PlayerData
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
	copy.lastOnline = timestamp
	return copy
end

local function save(session: Session, release: boolean): (Stored?, string?)
	local data = session.data
	assert(data, "Cannot save an unclaimed profile")
	local finishedAt = session.endedAt
	local copy = if finishedAt or not release then snapshot(data, finishedAt or os.time()) else nil
	return update(session, function(raw: unknown): (Stored?, string?)
		local current = if type(raw) == "table" then raw :: Record else nil
		local lock = if current then readLock(current.lock) else nil
		if not current or not lock or lock.jobId ~= JOB_ID or lock.token ~= session.token then
			return nil, "ownership lost"
		end
		local nextLock = if release
			then nil
			else { jobId = JOB_ID, token = session.token, timestamp = os.time() }
		return { data = copy or (current.data :: Types.PlayerData), lock = nextLock }, nil
	end, not release)
end

local function finish(session: Session)
	local userId = session.player.UserId
	local data = session.data
	if data then
		if session.memoryOnly then
			if session.endedAt then
				memoryProfiles[userId] = snapshot(data, session.endedAt)
			end
		else
			local saved, reason = save(session, true)
			if not saved and reason ~= "ownership lost" then
				warn(`[DataService] Final save failed for player_{userId}: {tostring(reason)}`)
			end
		end
	end
	sessions[userId] = nil
end

local function close(session: Session, callbacks: Lifecycle)
	if session.closing then
		return
	end
	session.closing = true
	if session.attached then
		callbacks.removing(session.player)
		session.endedAt = os.time()
	end
	if not session.busy then
		task.defer(finish, session)
	end
end

local function useStudioMemory()
	if not studioMemoryOnly then
		studioMemoryOnly = true
		warn(
			"[DataService] Studio DataStore access is disabled. Profiles are kept in this server's memory."
		)
	end
end

local function join(player: Player, callbacks: Lifecycle)
	local userId = player.UserId
	while sessions[userId] and not shuttingDown and player.Parent == Players do
		if sessions[userId].player == player then
			return
		end
		task.wait(0.25)
	end
	if shuttingDown or player.Parent ~= Players then
		return
	end
	local session: Session = {
		player = player,
		token = HttpService:GenerateGUID(false),
		attached = false,
		memoryOnly = studioMemoryOnly,
		busy = true,
		closing = false,
		saveAt = os.clock() + 1 + math.abs(userId) % Config.AUTOSAVE_INTERVAL,
	}
	sessions[userId] = session
	local failure: string? = nil
	if not session.memoryOnly then
		local loaded: Stored?
		loaded, failure = update(session, function(raw: unknown): (Stored?, string?)
			local now = os.time()
			local lock: Lock? = nil
			local data: Types.PlayerData?
			if raw == nil then
				data = defaultProfile()
			elseif type(raw) == "table" then
				local current = raw :: Record
				lock = readLock(current.lock)
				if current.lock ~= nil and not lock then
					return nil, "invalid profile lock"
				end
				if
					lock
					and (lock.jobId ~= JOB_ID or lock.token ~= session.token)
					and now - lock.timestamp < LOCK_TIMEOUT
				then
					return nil, "locked"
				end
				data = migrate(current.data)
			end
			if not data then
				return nil, "invalid profile"
			end
			return { data = data, lock = { jobId = JOB_ID, token = session.token, timestamp = now } },
				nil
		end)
		if loaded then
			session.data = loaded.data
			session.leaseAt = if loaded.lock then loaded.lock.timestamp else nil
		elseif failure == "studio access" then
			useStudioMemory()
			session.memoryOnly = true
		end
	end
	if session.memoryOnly then
		session.data = memoryProfiles[userId] or defaultProfile()
	end
	local data = session.data
	if data and not session.closing and not shuttingDown and player.Parent == Players then
		session.attached = true
		callbacks.loaded(player, data)
		session.busy = false
		if session.closing then
			finish(session)
		end
	else
		finish(session)
		if not data and not shuttingDown and player.Parent == Players then
			warn(`[DataService] Load failed for player_{userId}: {tostring(failure)}`)
			player:Kick(
				if failure == "locked"
					then "Your profile is still saving. Please rejoin in a moment."
					else "Your profile could not be loaded. Please try joining again."
			)
		end
	end
end

local function autosave(session: Session, callbacks: Lifecycle)
	local saved, reason = save(session, false)
	if saved and saved.lock then
		session.leaseAt = saved.lock.timestamp
	elseif reason == "ownership lost" and not session.closing then
		close(session, callbacks)
		session.player:Kick("Your profile was opened by another server. Please rejoin.")
	end
	session.busy = false
	if session.closing then
		finish(session)
	end
end

function DataService.bindLifecycle(
	loaded: (Player, Types.PlayerData) -> (),
	removing: (Player) -> ()
)
	lifecycle = { loaded = loaded, removing = removing }
end

function DataService.init()
	if STUDIO and game.GameId == 0 then
		useStudioMemory()
	end
end

function DataService.start()
	local callbacks = assert(lifecycle, "StateService must bind the profile lifecycle in init")
	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player)
			join(player, callbacks)
		end)
	)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player: Player)
			local session = sessions[player.UserId]
			if session and session.player == player then
				close(session, callbacks)
			end
		end)
	)
	game:BindToClose(function()
		shuttingDown = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, session in sessions do
			close(session, callbacks)
		end
		local deadline = os.clock() + SHUTDOWN_TIMEOUT
		while next(sessions) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player, callbacks)
	end
	while not shuttingDown do
		task.wait(1)
		local now = os.clock()
		for _, session in sessions do
			if not session.closing and session.attached and not session.memoryOnly then
				local leaseAt = session.leaseAt
				if leaseAt and os.time() - leaseAt >= LOCK_TIMEOUT - Config.AUTOSAVE_INTERVAL then
					close(session, callbacks)
					session.player:Kick("Your profile connection expired. Please rejoin.")
				elseif not session.busy and now >= session.saveAt then
					session.busy = true
					session.saveAt = now + Config.AUTOSAVE_INTERVAL
					task.spawn(autosave, session, callbacks)
				end
			end
		end
	end
end

return DataService
