--!strict

local Rules = require("../src/shared/GlobalLeaderboard")
local duration = Rules.SECONDS_PER_DAY
local midnight = 31 * duration
local counters: { [string]: number } = {}

Rules.accrue(counters, 20, midnight - 8)
assert(Rules.dailyScore(counters, 31) == 0)
local yesterday = Rules.dailyScore(counters, 30)
assert(Rules.displayScore("Daily", yesterday) == 20)

Rules.accrue(counters, 13, midnight + 5)
assert(Rules.displayScore("Daily", Rules.dailyScore(counters, 31)) == 5)
assert(Rules.dailyScore(counters, 30) == 0)
Rules.accrue(counters, 2, midnight + 7)
assert(Rules.displayScore("Daily", Rules.dailyScore(counters, 31)) == 7)

local min, max = Rules.dailyBounds(31)
local nextMin = Rules.dailyBounds(32)
assert(yesterday < min and max < nextMin)
assert(Rules.displayScore("Daily", min) == 1 and Rules.displayScore("Daily", max) == duration)
Rules.accrue(counters, 2 * duration, midnight + duration - 1)
assert(Rules.dailyScore(counters, 31) == max)

local ranking: Rules.Ranking = { count = 0, rank = 0 }
for index = 1, 103 do
	assert(Rules.rankNext(ranking, 700) == 1, `A tie crosses page boundaries at {index}`)
end
assert(Rules.rankNext(ranking, 400) == 104)
assert(Rules.rankNext(ranking, 200) == 105)
assert(Rules.displayScore("Robux", 400) == 400)

print("Global leaderboard: UTC rollover, score bounds, display decoding and tied ranks passed")
