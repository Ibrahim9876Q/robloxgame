--!strict

local Shared = game:GetService("ReplicatedStorage").Shared
local ProfileSchema = require(Shared.ProfileSchema)
local Types = require(Shared.Types)
local LeaderboardStore = require(script.Parent.LeaderboardStore)
local ProfileStore = require(script.Parent.ProfileStore)

local ProfileReset = {}

function ProfileReset.fresh(previous: Types.ProfileData, now: number): Types.ProfileData
	local data = ProfileSchema.new(now)
	-- Acknowledge previously saved purchase IDs if Roblox redelivers them after the wipe.
	data.purchases = table.clone(previous.purchases)
	return data
end

function ProfileReset.claim(
	userId: number,
	token: string,
	ownSession: boolean
): (ProfileStore.Stored?, string?)
	return ProfileStore.update(userId, function(raw)
		if type(raw) ~= "table" then
			return nil, if raw == nil then "no profile" else "invalid profile"
		end
		local current = raw :: ProfileStore.Record
		local lock = ProfileStore.readLock(current.lock)
		if current.lock ~= nil and not lock then
			return nil, "invalid profile lock"
		end
		local owns = ProfileStore.owns(lock, token)
		if ownSession and not owns then
			return nil, "ownership lost"
		end
		local now = os.time()
		if lock and not owns and now - lock.timestamp < ProfileStore.LOCK_TIMEOUT then
			return nil, "active elsewhere"
		end
		local previous = ProfileSchema.migrate(current.data)
		if not previous then
			return nil, "invalid profile"
		end
		return {
			data = ProfileReset.fresh(previous, now),
			lock = ProfileStore.lock(token),
			leaderboardResetPending = true,
			freshReset = true,
		},
			nil
	end)
end

-- Persist the reset before clearing its projections. If any ordered write fails,
-- keep the marker under the same profile key so the next claimant resumes cleanup.
function ProfileReset.complete(
	userId: number,
	token: string,
	release: boolean
): (ProfileStore.Stored?, string?)
	local leaseDeadline = os.time() + ProfileStore.LOCK_TIMEOUT - 30
	local cleared = LeaderboardStore.clear(userId, function()
		return os.time() < leaseDeadline
	end)
	local updated, failure = ProfileStore.update(userId, function(raw)
		local current = if type(raw) == "table" then raw :: ProfileStore.Record else nil
		if not current or not ProfileStore.owns(ProfileStore.readLock(current.lock), token) then
			return nil, "ownership lost"
		end
		local data = table.clone(current.data :: Types.ProfileData)
		if cleared and not release then
			data.lastOnline = os.time()
		end
		return {
			data = data,
			lock = if release or not cleared then nil else ProfileStore.lock(token),
			leaderboardResetPending = if cleared then nil else true,
			freshReset = if release or not cleared then true else nil,
		},
			nil
	end)
	if not updated then
		return nil, failure
	end
	return updated, if cleared then nil else "leaderboard cleanup pending"
end

return ProfileReset
