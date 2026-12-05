--!strict

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local ProfileSchema = require(Shared.ProfileSchema)
local Types = require(Shared.Types)

export type Record = { [string]: unknown }
export type Lock = { jobId: string, token: string, timestamp: number }
export type Stored = {
	data: Types.ProfileData,
	lock: Lock?,
	leaderboardResetPending: boolean?,
	freshReset: boolean?,
}
export type Transform = (unknown) -> (Stored?, string?)

local ProfileStore = {}
ProfileStore.LOCK_TIMEOUT = 5 * 60
local STORE_NAME = "EssenceIncremental_v1"
local ATTEMPTS = 5
local JOB_ID = game.JobId
local STUDIO = RunService:IsStudio()
local store: GlobalDataStore? = nil

function ProfileStore.readLock(raw: unknown): Lock?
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

function ProfileStore.lock(token: string): Lock
	return { jobId = JOB_ID, token = token, timestamp = os.time() }
end

function ProfileStore.owns(lock: Lock?, token: string): boolean
	return lock ~= nil and lock.jobId == JOB_ID and lock.token == token
end

function ProfileStore.update(
	userId: number,
	transform: Transform,
	interrupted: (() -> boolean)?
): (Stored?, string?)
	local key = `player_{userId}`
	local reason: string? = nil
	for attempt = 1, ATTEMPTS do
		if interrupted and interrupted() then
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

function ProfileStore.claim(userId: number, token: string): (Stored?, string?, boolean)
	local freshReset = false
	local claimed, failure = ProfileStore.update(userId, function(raw)
		local now = os.time()
		local data: Types.ProfileData?
		local cleanupPending = false
		freshReset = false
		if raw == nil then
			data = ProfileSchema.new(now)
		elseif type(raw) == "table" then
			local current = raw :: Record
			local lock = ProfileStore.readLock(current.lock)
			if current.lock ~= nil and not lock then
				return nil, "invalid profile lock"
			end
			if
				lock
				and not ProfileStore.owns(lock, token)
				and now - lock.timestamp < ProfileStore.LOCK_TIMEOUT
			then
				return nil, "locked"
			end
			data = ProfileSchema.migrate(current.data)
			cleanupPending = current.leaderboardResetPending == true
			freshReset = current.freshReset == true
			if data and freshReset then
				data.lastOnline = now
			end
		end
		if not data then
			return nil, "invalid profile"
		end
		return {
			data = data,
			lock = ProfileStore.lock(token),
			leaderboardResetPending = if cleanupPending then true else nil,
			freshReset = if cleanupPending then true else nil,
		},
			nil
	end)
	return claimed, failure, freshReset
end

return ProfileStore
