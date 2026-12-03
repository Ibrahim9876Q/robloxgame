--!strict
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local ProfileSchema = require(Shared.ProfileSchema)
local ReceiptHistory = require(Shared.ReceiptHistory)
local Types = require(Shared.Types)

type Record = { [string]: unknown }
type Lock = { jobId: string, token: string, timestamp: number }
type Stored = { data: Types.ProfileData, lock: Lock? }
type Session = {
	player: Player,
	token: string,
	data: Types.ProfileData?,
	attached: boolean,
	memoryOnly: boolean,
	busy: boolean,
	closing: boolean,
	endedAt: number?,
	leaseAt: number?,
	saveAt: number,
	savedPurchases: ReceiptHistory.History,
	awaitingReceipts: { [string]: number },
}
type Lifecycle = { loaded: (Player, Types.ProfileData) -> (), removing: (Player) -> () }
type Transform = (unknown) -> (Stored?, string?)

local STORE_NAME = "EssenceIncremental_v1"
local LOCK_TIMEOUT = 5 * 60
local SHUTDOWN_TIMEOUT = 25
local ATTEMPTS = 5
local JOB_ID = game.JobId
local STUDIO = RunService:IsStudio()

local DataService = {}
local sessions: { [number]: Session } = {}
local memoryProfiles: { [number]: Types.ProfileData } = {}
local connections: { RBXScriptConnection } = {}
local lifecycle: Lifecycle? = nil
local store: GlobalDataStore? = nil
local studioMemoryOnly = false
local shuttingDown = false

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
		and ProfileSchema.isWhole(timestamp)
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
					-- wording in a published place opened in Studio with API access off
					or string.find(message, "api access is not enabled", 1, true)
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

local function receiptSnapshot(session: Session, timestamp: number): Types.ProfileData
	local data = session.data
	assert(data, "Cannot save an unclaimed profile")
	local copy = ProfileSchema.snapshot(data, timestamp)
	ReceiptHistory.prune(copy.purchases, session.savedPurchases, session.awaitingReceipts)
	return copy
end

local function confirmSavedReceipts(session: Session, saved: Types.ProfileData)
	local data = assert(session.data, "Cannot accept a save for an unclaimed profile")
	for id in session.savedPurchases do
		if saved.purchases[id] == nil then
			data.purchases[id] = nil
		end
	end
	session.savedPurchases = saved.purchases
end

local function save(session: Session, release: boolean): (Stored?, string?)
	local finishedAt = session.endedAt
	local copy = if finishedAt or not release
		then receiptSnapshot(session, finishedAt or os.time())
		else nil
	return update(session, function(raw: unknown): (Stored?, string?)
		local current = if type(raw) == "table" then raw :: Record else nil
		local lock = if current then readLock(current.lock) else nil
		if not current or not lock or lock.jobId ~= JOB_ID or lock.token ~= session.token then
			return nil, "ownership lost"
		end
		local nextLock = if release
			then nil
			else { jobId = JOB_ID, token = session.token, timestamp = os.time() }
		return { data = copy or (current.data :: Types.ProfileData), lock = nextLock }, nil
	end, not release)
end

local function finish(session: Session)
	local userId = session.player.UserId
	local data = session.data
	if data then
		if session.memoryOnly then
			if session.endedAt then
				memoryProfiles[userId] = receiptSnapshot(session, session.endedAt)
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
		savedPurchases = {},
		awaitingReceipts = {},
	}
	sessions[userId] = session
	local failure: string? = nil
	if not session.memoryOnly then
		local loaded: Stored?
		loaded, failure = update(session, function(raw: unknown): (Stored?, string?)
			local now = os.time()
			local lock: Lock? = nil
			local data: Types.ProfileData?
			if raw == nil then
				data = ProfileSchema.new(now)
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
				data = ProfileSchema.migrate(current.data)
			end
			if not data then
				return nil, "invalid profile"
			end
			return { data = data, lock = { jobId = JOB_ID, token = session.token, timestamp = now } },
				nil
		end)
		if loaded then
			session.data = loaded.data
			session.savedPurchases = table.clone(loaded.data.purchases)
			session.leaseAt = if loaded.lock then loaded.lock.timestamp else nil
		elseif failure == "studio access" then
			useStudioMemory()
			session.memoryOnly = true
		end
	end
	if session.memoryOnly then
		local saved = memoryProfiles[userId]
		session.data = if saved then ProfileSchema.migrate(saved) else ProfileSchema.new(os.time())
		if session.data then
			session.savedPurchases = table.clone(session.data.purchases)
		end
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
		confirmSavedReceipts(session, saved.data)
	elseif reason == "ownership lost" and not session.closing then
		close(session, callbacks)
		session.player:Kick("Your profile was opened by another server. Please rejoin.")
	end
	session.busy = false
	if session.closing then
		finish(session)
	end
end

local function confirmReceipt(session: Session, callbacks: Lifecycle, purchaseId: string): boolean
	local deadline = os.clock() + SHUTDOWN_TIMEOUT
	while session.attached and not session.closing and os.clock() < deadline do
		if session.savedPurchases[purchaseId] ~= nil then
			return true
		end
		local data = session.data
		if not data or data.purchases[purchaseId] == nil then
			return false
		end
		if session.memoryOnly then
			local saved = receiptSnapshot(session, os.time())
			memoryProfiles[session.player.UserId] = saved
			confirmSavedReceipts(session, saved)
			return true
		end
		if not session.busy then
			session.busy = true
			session.saveAt = os.clock() + Config.AUTOSAVE_INTERVAL
			autosave(session, callbacks)
			return session.savedPurchases[purchaseId] ~= nil
		end
		task.wait(0.1)
	end
	return false
end

function DataService.saveReceipt(player: Player, purchaseId: string): boolean
	local session = sessions[player.UserId]
	local callbacks = lifecycle
	if
		not session
		or session.player ~= player
		or not callbacks
		or (session.memoryOnly and not STUDIO)
	then
		return false
	end
	local waiting = session.awaitingReceipts
	waiting[purchaseId] = (waiting[purchaseId] or 0) + 1
	local confirmed = confirmReceipt(session, callbacks, purchaseId)
	local outstanding = waiting[purchaseId] - 1
	if outstanding > 0 then
		waiting[purchaseId] = outstanding
	else
		waiting[purchaseId] = nil
	end
	return confirmed
end

function DataService.bindLifecycle(
	loaded: (Player, Types.ProfileData) -> (),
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
