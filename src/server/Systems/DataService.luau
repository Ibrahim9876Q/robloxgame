--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local LeaderboardRules = require(Shared.GlobalLeaderboard)
local ProfileSchema = require(Shared.ProfileSchema)
local ReceiptHistory = require(Shared.ReceiptHistory)
local Types = require(Shared.Types)
local Persistence = script.Parent.Parent.Persistence
local LeaderboardStore = require(Persistence.LeaderboardStore)
local ProfileReset = require(Persistence.ProfileReset)
local ProfileStore = require(Persistence.ProfileStore)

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
	published: LeaderboardStore.Scores,
}
type Lifecycle = { loaded: (Player, Types.ProfileData) -> (), removing: (Player) -> () }

local LOCK_TIMEOUT = ProfileStore.LOCK_TIMEOUT
local SHUTDOWN_TIMEOUT = 25
local STUDIO = RunService:IsStudio()

local DataService = {}
local sessions: { [number]: Session } = {}
local memoryProfiles: { [number]: Types.ProfileData } = {}
local memoryFreshReset: { [number]: boolean } = {}
local connections: { RBXScriptConnection } = {}
local lifecycle: Lifecycle? = nil
local resetting: { [number]: boolean } = {}
local studioMemoryOnly = false
local shuttingDown = false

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

local function save(session: Session, release: boolean): (ProfileStore.Stored?, string?)
	local copy = if release then nil else receiptSnapshot(session, session.endedAt or os.time())
	return ProfileStore.update(
		session.player.UserId,
		function(raw)
			local current = if type(raw) == "table" then raw :: ProfileStore.Record else nil
			if
				not current
				or not ProfileStore.owns(ProfileStore.readLock(current.lock), session.token)
			then
				return nil, "ownership lost"
			end
			return {
				data = copy or (current.data :: Types.ProfileData),
				lock = if release then nil else ProfileStore.lock(session.token),
				leaderboardResetPending = if current.leaderboardResetPending == true
					then true
					else nil,
				freshReset = if current.freshReset == true then true else nil,
			},
				nil
		end,
		if release or session.endedAt
			then nil
			else function()
				return session.closing
			end
	)
end

local function publish(session: Session, data: Types.ProfileData, duringClose: boolean)
	LeaderboardStore.publish(session.player.UserId, data, session.published, function()
		local leaseAt = session.leaseAt
		return (duringClose or not session.closing)
			and (session.memoryOnly or (leaseAt ~= nil and os.time() - leaseAt < LOCK_TIMEOUT - 30))
	end)
end

local function finish(session: Session)
	local userId = session.player.UserId
	if resetting[userId] then
		return
	end
	session.busy = true
	local data = session.data
	if data then
		if session.memoryOnly then
			if session.endedAt then
				local saved = receiptSnapshot(session, session.endedAt)
				memoryProfiles[userId] = saved
				publish(session, saved, true)
			end
		else
			if session.endedAt then
				local saved, reason = save(session, false)
				if saved and saved.lock then
					session.leaseAt = saved.lock.timestamp
					publish(session, saved.data, true)
				elseif reason ~= "ownership lost" then
					-- Keep the lease when the final save fails so a rejoin cannot
					-- immediately overwrite the last confirmed snapshot.
					warn(`[DataService] Final save failed for player_{userId}: {tostring(reason)}`)
					sessions[userId] = nil
					return
				end
			end
			local released, reason = save(session, true)
			if not released and reason ~= "ownership lost" then
				warn(`[DataService] Final release failed for player_{userId}: {tostring(reason)}`)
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
	if not session.busy and not resetting[session.player.UserId] then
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
	while
		(sessions[userId] or resetting[userId])
		and not shuttingDown
		and player.Parent == Players
	do
		local current = sessions[userId]
		if current and current.player == player then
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
		published = {},
	}
	sessions[userId] = session
	local failure: string? = nil
	local freshReset = false
	if not session.memoryOnly then
		local loaded: ProfileStore.Stored?
		loaded, failure, freshReset = ProfileStore.claim(userId, session.token)
		if loaded and loaded.leaderboardResetPending then
			if STUDIO then
				failure = "leaderboard cleanup pending"
				save(session, true)
				loaded = nil
			else
				loaded, failure = ProfileReset.complete(userId, session.token, false)
			end
		end
		if loaded and not failure then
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
		freshReset = memoryFreshReset[userId] == true
		memoryFreshReset[userId] = nil
		if session.data then
			session.savedPurchases = table.clone(session.data.purchases)
		end
	end
	local data = session.data
	if data and not session.closing and not shuttingDown and player.Parent == Players then
		if freshReset then
			data.lastOnline = os.time()
		end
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

local function autosave(session: Session, callbacks: Lifecycle, updateBoards: boolean?)
	local saved, reason = save(session, false)
	if saved and saved.lock then
		session.leaseAt = saved.lock.timestamp
		confirmSavedReceipts(session, saved.data)
		if updateBoards then
			publish(session, saved.data, false)
		end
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

function DataService.leaderboardPages(
	mode: LeaderboardRules.Mode,
	day: number
): LeaderboardStore.Pages?
	return LeaderboardStore.pages(mode, day)
end

function DataService.canAdvanceLeaderboard(): boolean
	return LeaderboardStore.canAdvance()
end

function DataService.hasLeaderboardScore(
	player: Player,
	mode: LeaderboardRules.Mode,
	day: number
): boolean
	local session = sessions[player.UserId]
	local score = if session
			and session.player == player
			and not session.closing
		then session.published[mode]
		else nil
	return score ~= nil and (mode ~= "Daily" or score >= LeaderboardRules.dailyBounds(day))
end

function DataService.resetProfile(userId: number): (boolean, string?)
	local callbacks = lifecycle
	if not callbacks or shuttingDown or resetting[userId] then
		return false, "busy"
	end
	local session = sessions[userId]
	if session and (not session.attached or session.closing) then
		return false, "busy"
	end
	if STUDIO and (not session or not session.memoryOnly) then
		return false, "Studio resets require a local memory profile"
	end

	resetting[userId] = true
	if session then
		close(session, callbacks)
		local deadline = os.clock() + SHUTDOWN_TIMEOUT
		while session.busy and os.clock() < deadline do
			task.wait(0.1)
		end
		if session.busy then
			resetting[userId] = nil
			session.player:Kick("Your profile is still saving. Please rejoin.")
			return false, "busy"
		end
	end

	local committed = false
	local failure: string? = nil
	if session and session.memoryOnly then
		local previous = assert(session.data, "Cannot reset an unclaimed Studio profile")
		local fresh = ProfileReset.fresh(previous, os.time())
		fresh.purchases = table.clone(session.savedPurchases)
		memoryProfiles[userId] = fresh
		memoryFreshReset[userId] = true
		LeaderboardStore.clear(userId)
		committed = true
	else
		local token = if session then session.token else HttpService:GenerateGUID(false)
		local claimed: ProfileStore.Stored?
		claimed, failure = ProfileReset.claim(userId, token, session ~= nil)
		if claimed then
			committed = true
			local _, cleanupFailure = ProfileReset.complete(userId, token, true)
			failure = cleanupFailure
		end
	end
	resetting[userId] = nil
	if session then
		if committed then
			sessions[userId] = nil
		else
			finish(session)
		end
		session.player:Kick(
			if not committed
				then "Your reset could not be confirmed. Please rejoin."
				elseif
					failure
				then "Your progress was reset. Leaderboard cleanup is pending. Please rejoin."
				else "Your progress was reset. Rejoin to start fresh."
		)
	end
	return committed, failure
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
		while (next(sessions) or next(resetting)) and os.clock() < deadline do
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
			if not session.closing and session.attached then
				local leaseAt = session.leaseAt
				if leaseAt and os.time() - leaseAt >= LOCK_TIMEOUT - Config.AUTOSAVE_INTERVAL then
					close(session, callbacks)
					session.player:Kick("Your profile connection expired. Please rejoin.")
				elseif not session.busy and now >= session.saveAt then
					session.busy = true
					session.saveAt = now + Config.AUTOSAVE_INTERVAL
					if session.memoryOnly then
						local saved = receiptSnapshot(session, os.time())
						publish(session, saved, false)
						session.busy = false
					else
						task.spawn(autosave, session, callbacks, true)
					end
				end
			end
		end
	end
end

return DataService
