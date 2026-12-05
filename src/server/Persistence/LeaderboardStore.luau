--!strict

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Rules = require(Shared.GlobalLeaderboard)
local Types = require(Shared.Types)

export type Entry = { key: string, value: number }
export type Scores = { [Rules.Mode]: number }
export type Pages = {
	current: () -> { Entry },
	finished: () -> boolean,
	advance: () -> boolean,
}

local LeaderboardStore = {}
local STUDIO = RunService:IsStudio()
local PAGE_SIZE = 100
local ATTEMPTS = 3
local MAX_INTEGER = 2 ^ 53 - 1
local stores: { [Rules.Mode]: OrderedDataStore } = {}
local studioScores: { [Rules.Mode]: { [string]: number } } = {}
for _, id in Rules.modes() do
	local mode: Rules.Mode = id :: Rules.Mode
	studioScores[mode] = {}
end

local function store(mode: Rules.Mode): OrderedDataStore
	local cached = stores[mode]
	if not cached then
		cached = DataStoreService:GetOrderedDataStore("EssenceGlobal_" .. mode .. "_v1")
		stores[mode] = cached
	end
	return cached
end

local function retry<T>(operation: string, call: () -> T, canContinue: (() -> boolean)?): T?
	for attempt = 1, ATTEMPTS do
		if canContinue and not canContinue() then
			return nil
		end
		local ok, result = pcall(call)
		if ok then
			return result
		end
		warn(`[LeaderboardStore] {operation} attempt {attempt}: {tostring(result)}`)
		if attempt < ATTEMPTS then
			task.wait(2 ^ (attempt - 1) + math.random() * 0.25)
		end
	end
	return nil
end

local function available(request: Enum.DataStoreRequestType): boolean
	return DataStoreService:GetRequestBudgetForRequestType(request) > 0
end

function LeaderboardStore.publish(
	userId: number,
	data: Types.ProfileData,
	published: Scores,
	valid: () -> boolean
)
	local key = tostring(userId)
	local daily = Rules.dailyScore(data.counters, Rules.day(os.time()))
	local ascensions = (data.counters.ascensionsLifetime or 0)
		+ math.max(0, data.ascensions - (data.counters.ascensionsTracked or 0))
	local desired: Scores = {
		Daily = daily,
		Overall = data.playTime,
		Ascensions = ascensions,
		Rebirths = data.rebirthsLifetime or 0,
		Robux = data.robuxSpent,
	}
	for _, id in Rules.modes() do
		local mode: Rules.Mode = id :: Rules.Mode
		local score = math.clamp(math.floor(desired[mode]), 0, MAX_INTEGER)
		-- A new UTC day is excluded by the daily query range until there is positive playtime.
		if score > 0 and score ~= published[mode] and valid() then
			if STUDIO then
				studioScores[mode][key] = score
				published[mode] = score
			elseif available(Enum.DataStoreRequestType.OrderedWrite) then
				local written = retry(mode .. " write", function()
					store(mode):SetAsync(key, score)
					return true
				end, valid)
				if written then
					published[mode] = score
				end
			end
		end
	end
end

function LeaderboardStore.clear(userId: number, valid: (() -> boolean)?): boolean
	local key = tostring(userId)
	local allCleared = true
	for _, id in Rules.modes() do
		local mode: Rules.Mode = id :: Rules.Mode
		if STUDIO then
			studioScores[mode][key] = nil
		else
			local cleared = retry(mode .. " reset", function()
				store(mode):RemoveAsync(key)
				return true
			end, valid)
			allCleared = allCleared and cleared == true
		end
	end
	return allCleared
end

function LeaderboardStore.pages(mode: Rules.Mode, day: number): Pages?
	local min, max = 1, nil
	if mode == "Daily" then
		min, max = Rules.dailyBounds(day)
	end
	if STUDIO then
		local rows: { Entry } = {}
		for key, value in studioScores[mode] do
			if value >= min and (not max or value <= max) then
				table.insert(rows, { key = key, value = value })
			end
		end
		table.sort(rows, function(a, b)
			return if a.value == b.value then a.key < b.key else a.value > b.value
		end)
		return {
			current = function()
				return rows
			end,
			finished = function()
				return true
			end,
			advance = function()
				return false
			end,
		}
	end
	if not available(Enum.DataStoreRequestType.OrderedList) then
		return nil
	end
	local pages = retry(mode .. " list", function()
		return store(mode):GetSortedAsync(false, PAGE_SIZE, min, max)
	end)
	if not pages then
		return nil
	end
	return {
		current = function()
			return pages:GetCurrentPage() :: { Entry }
		end,
		finished = function()
			return pages.IsFinished
		end,
		advance = function()
			return retry(mode .. " next page", function()
				pages:AdvanceToNextPageAsync()
				return true
			end) == true
		end,
	}
end

function LeaderboardStore.canAdvance(): boolean
	return STUDIO
		or DataStoreService:GetRequestBudgetForRequestType(
				Enum.DataStoreRequestType.OrderedList
			)
			> 2
end

return LeaderboardStore
