--!strict

export type Mode = "Daily" | "Overall" | "Ascensions" | "Rebirths" | "Robux"
export type Board = "Playtime" | "Progress" | "Spending"
export type Row = { userId: number, username: string, score: number, rank: number }
export type Feed = { rows: { Row }, resetAt: number? }

local modes: { Mode } = { "Daily", "Overall", "Ascensions", "Rebirths", "Robux" }
table.freeze(modes)
local GlobalLeaderboard = {}
GlobalLeaderboard.TOP_COUNT = 50
GlobalLeaderboard.SECONDS_PER_DAY = 86400
GlobalLeaderboard.DAILY_DAY = "dailyPlayTimeDay"
GlobalLeaderboard.DAILY_SECONDS = "dailyPlayTimeSeconds"
GlobalLeaderboard.FOLDER = "GlobalLeaderboards"
GlobalLeaderboard.TAG = "GlobalLeaderboardFace"
GlobalLeaderboard.RANK_PREFIX = "GlobalRank"

local DAY = GlobalLeaderboard.SECONDS_PER_DAY
local STRIDE = DAY + 1

function GlobalLeaderboard.modes(): { Mode }
	return modes
end

function GlobalLeaderboard.day(timestamp: number): number
	return math.floor(timestamp / DAY)
end

-- Attribute elapsed session time to the current UTC day, including sessions spanning midnight.
function GlobalLeaderboard.accrue(counters: { [string]: number }, elapsed: number, now: number)
	local day = GlobalLeaderboard.day(now)
	local start = day * DAY
	local carried = if counters[GlobalLeaderboard.DAILY_DAY] == day
		then counters[GlobalLeaderboard.DAILY_SECONDS] or 0
		else 0
	counters[GlobalLeaderboard.DAILY_DAY] = day
	counters[GlobalLeaderboard.DAILY_SECONDS] =
		math.min(DAY, carried + math.min(elapsed, now - start))
end

-- A single key per player hides expired daily scores via the query range and lets a reset remove them.
function GlobalLeaderboard.dailyBounds(day: number): (number, number)
	return day * STRIDE + 1, day * STRIDE + DAY
end

function GlobalLeaderboard.dailyScore(counters: { [string]: number }, day: number): number
	local seconds = counters[GlobalLeaderboard.DAILY_SECONDS] or 0
	if counters[GlobalLeaderboard.DAILY_DAY] ~= day or seconds <= 0 then
		return 0
	end
	return day * STRIDE + math.min(DAY, math.floor(seconds))
end

function GlobalLeaderboard.displayScore(mode: Mode, score: number): number
	return if mode == "Daily" then score % STRIDE else score
end

export type Ranking = { count: number, lastScore: number?, rank: number }

-- Competition ranking: equal scores share a rank, even across page boundaries.
function GlobalLeaderboard.rankNext(ranking: Ranking, score: number): number
	ranking.count += 1
	if ranking.lastScore ~= score then
		ranking.lastScore = score
		ranking.rank = ranking.count
	end
	return ranking.rank
end

return GlobalLeaderboard
