--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local Rules = require(ReplicatedStorage.Shared.GlobalLeaderboard)
local DataService = require(script.Parent.DataService)

type Name = { value: string?, expiresAt: number }
type Board = {
	value: StringValue,
	feed: Rules.Feed,
	version: number,
	refreshAt: number,
	scoring: boolean,
}

local Leaderboards = {}
local REFRESH_INTERVAL = 90
local PAGE_INTERVAL = 3
local NAME_TTL = 30 * 60
local FALLBACK_TTL = 3 * 60
local boards: { [Rules.Mode]: Board } = {}
local names: { [number]: Name } = {}
local lookingUp: { [number]: boolean } = {}
local hiddenUntil: { [number]: number } = {}
local stopped = false

local function resolveNames(rows: { Rules.Row })
	local now = os.clock()
	local missing: { number } = {}
	for _, row in rows do
		local id = row.userId
		local player = Players:GetPlayerByUserId(id)
		if player then
			names[id] = { value = player.Name, expiresAt = now + NAME_TTL }
		elseif id > 0 and not names[id] and not lookingUp[id] then
			lookingUp[id] = true
			table.insert(missing, id)
		end
	end
	if #missing > 0 then
		local ok, users = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
		if ok then
			for _, user in users do
				names[user.Id] = { value = user.Username, expiresAt = now + NAME_TTL }
			end
		end
		for _, id in missing do
			names[id] = names[id] or { value = nil, expiresAt = now + FALLBACK_TTL }
			lookingUp[id] = nil
		end
	end
	for _, row in rows do
		local name = names[row.userId]
		row.username = (if name then name.value else nil) or `User {row.userId}`
	end
end

local function replicate(board: Board, feed: Rules.Feed)
	board.feed = feed
	board.value.Value = HttpService:JSONEncode(feed)
end

local function scan(mode: Rules.Mode, board: Board, day: number, scanRanks: boolean)
	local version = board.version
	local daily = mode == "Daily"
	local rankAttribute = Rules.RANK_PREFIX .. mode
	local function current(): boolean
		return not stopped
			and version == board.version
			and (not daily or day == Rules.day(os.time()))
	end

	local pages = DataService.leaderboardPages(mode, day)
	if not pages or not current() then
		return
	end
	local online: { [number]: Player } = {}
	local pending: { [number]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		online[id] = player
		if scanRanks and DataService.hasLeaderboardScore(player, mode, day) then
			pending[id] = true
		end
	end

	local rows: { Rules.Row } = {}
	local ranking: Rules.Ranking = { count = 0, rank = 0 }
	local topPublished = false
	while current() do
		for _, entry in pages.current() do
			local userId = tonumber(entry.key)
			if userId and (hiddenUntil[userId] or 0) <= os.clock() then
				local rank = Rules.rankNext(ranking, entry.value)
				local score = Rules.displayScore(mode, entry.value)
				local player = online[userId]
				if player and player.Parent == Players then
					player:SetAttribute(rankAttribute, `{rank}|{score}|{day}`)
					pending[userId] = nil
				end
				if #rows < Rules.TOP_COUNT then
					table.insert(
						rows,
						{ userId = userId, username = "", rank = rank, score = score }
					)
				end
			end
		end
		if not topPublished and (#rows >= Rules.TOP_COUNT or pages.finished()) then
			resolveNames(rows)
			if not current() then
				return
			end
			replicate(board, {
				rows = rows,
				resetAt = if daily then (day + 1) * Rules.SECONDS_PER_DAY else nil,
			})
			topPublished = true
		end
		if pages.finished() or (#rows >= Rules.TOP_COUNT and not next(pending)) then
			break
		end
		task.wait(PAGE_INTERVAL)
		while current() and not DataService.canAdvanceLeaderboard() do
			task.wait(PAGE_INTERVAL)
		end
		if not current() or not pages.advance() then
			break
		end
	end
end

function Leaderboards.forget(userId: number)
	hiddenUntil[userId] = os.clock() + 15
	for _, board in boards do
		board.version += 1
		board.refreshAt = os.clock() + 15
		local rows: { Rules.Row } = {}
		for _, row in board.feed.rows do
			if row.userId ~= userId then
				table.insert(rows, row)
			end
		end
		replicate(board, { rows = rows, resetAt = board.feed.resetAt })
	end
end

function Leaderboards.init()
	local folder = Instance.new("Folder")
	folder.Name = Rules.FOLDER
	for index, id in Rules.modes() do
		local mode: Rules.Mode = id :: Rules.Mode
		local value = Instance.new("StringValue")
		value.Name = mode
		value.Parent = folder
		boards[mode] = {
			value = value,
			feed = { rows = {} },
			version = 0,
			refreshAt = os.clock() + index * 2 + math.random() * 4,
			scoring = false,
		}
	end
	folder.Parent = ReplicatedStorage
	game:BindToClose(function()
		stopped = true
	end)
end

function Leaderboards.start()
	for id, board in boards do
		local mode: Rules.Mode = id :: Rules.Mode
		task.spawn(function()
			local previousDay = Rules.day(os.time())
			while not stopped do
				local now, day = os.clock(), Rules.day(os.time())
				if mode == "Daily" and day ~= previousDay then
					board.refreshAt = now
					previousDay = day
				end
				if now >= board.refreshAt then
					board.refreshAt = now + REFRESH_INTERVAL
					local scanRanks = not board.scoring
					if scanRanks then
						board.scoring = true
					end
					task.spawn(function()
						local ok, failure = pcall(function()
							scan(mode, board, day, scanRanks)
							return true
						end)
						if scanRanks then
							board.scoring = false
						end
						if not ok then
							warn(`[Leaderboards] {mode} refresh failed: {tostring(failure)}`)
						end
					end)
				end
				task.wait(1)
			end
		end)
	end
	while not stopped do
		task.wait(60)
		local now = os.clock()
		for id, name in names do
			if name.expiresAt <= now then
				names[id] = nil
			end
		end
		for id, expiry in hiddenUntil do
			if expiry <= now then
				hiddenUntil[id] = nil
			end
		end
	end
end

return Leaderboards
