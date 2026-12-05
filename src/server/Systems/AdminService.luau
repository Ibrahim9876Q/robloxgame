--!strict

local GroupService = game:GetService("GroupService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)
local Leaderboards = require(script.Parent.Leaderboards)

type Confirmation = { userId: number, name: string, code: string, expiresAt: number }
type Notice = "info" | "success" | "error"

local AdminService = {}
local CONFIRM_SECONDS = 45
local pending: { [Player]: Confirmation } = {}
local lastUse: { [Player]: number } = {}
local busy: { [Player]: boolean } = {}

local function notify(actor: Player, text: string, kind: Notice)
	if actor.Parent == Players then
		Net.event("Notify"):FireClient(actor, { text = text, kind = kind })
	end
end

local function isOwner(actor: Player): boolean
	if RunService:IsStudio() and game.GameId == 0 then
		return true -- Unpublished Studio uses memory profiles only.
	end
	if game.CreatorType == Enum.CreatorType.User then
		return actor.UserId == game.CreatorId
	end
	local ok, result: unknown = pcall(GroupService.GetGroupInfoAsync, GroupService, game.CreatorId)
	if not ok or type(result) ~= "table" then
		return false
	end
	local owner = (result :: { [string]: unknown }).Owner
	return type(owner) == "table" and (owner :: { [string]: unknown }).Id == actor.UserId
end

local function target(actor: Player, word: string): (number?, string?)
	local name = string.lower(word)
	if name == "me" then
		return actor.UserId, actor.Name
	end
	if #word > 20 or not string.match(word, "^[%w_]+$") then
		return nil, nil
	end
	for _, player in Players:GetPlayers() do
		if string.lower(player.Name) == name then
			return player.UserId, player.Name
		end
	end
	if RunService:IsStudio() then
		return nil, nil
	end
	local ok, userId = pcall(Players.GetUserIdFromNameAsync, Players, word)
	return if ok and userId > 0 then userId else nil, word
end

local function execute(actor: Player, message: string)
	if not isOwner(actor) or actor.Parent ~= Players then
		return
	end
	local word, code = string.match(message, "^%S+%s+(%S+)%s*(%S*)%s*$")
	if not word then
		notify(actor, "Use /resetstats <username|me> to request a reset.", "info")
		return
	end
	if string.lower(word) ~= "confirm" then
		if code ~= "" then
			notify(actor, "Use /resetstats <username|me> to request a reset.", "info")
			return
		end
		local userId, name = target(actor, word)
		if actor.Parent ~= Players then
			return
		end
		pending[actor] = nil
		if not userId or not name then
			notify(actor, "Use the target's exact Roblox username or me.", "error")
			return
		end
		local challenge = string.sub(HttpService:GenerateGUID(false), 1, 8)
		pending[actor] = {
			userId = userId,
			name = name,
			code = challenge,
			expiresAt = os.clock() + CONFIRM_SECONDS,
		}
		notify(
			actor,
			`Wipe @{name}? Type /resetstats confirm {challenge} within {CONFIRM_SECONDS}s.`,
			"info"
		)
		return
	end

	local confirmation = pending[actor]
	pending[actor] = nil
	if not confirmation or confirmation.code ~= code or confirmation.expiresAt < os.clock() then
		notify(
			actor,
			"Confirmation invalid or expired. Start with /resetstats <username|me>.",
			"error"
		)
		return
	end
	local reset, failure = DataService.resetProfile(confirmation.userId)
	if reset then
		Leaderboards.forget(confirmation.userId)
		print(
			`[AdminService] User {actor.UserId} reset profile {confirmation.userId} ({failure or "complete"}).`
		)
		if failure then
			notify(actor, `@{confirmation.name} was reset. Leaderboard cleanup is pending.`, "info")
		else
			notify(actor, `@{confirmation.name} was reset. Leaderboard entries cleared.`, "success")
		end
	else
		local detail = if failure == "active elsewhere"
			then "Have the target leave their server and retry."
			elseif failure == "no profile" then "That user has no saved profile."
			elseif failure == "Studio resets require a local memory profile" then failure
			else "The reset could not be confirmed. Try again shortly."
		notify(actor, detail, "error")
	end
end

local function trigger(source: TextSource, message: string)
	local actor = Players:GetPlayerByUserId(source.UserId)
	if not actor or not table.find(Config.DEV_USER_IDS, actor.UserId) or #message > 96 then
		return
	end
	local now = os.clock()
	if busy[actor] or now - (lastUse[actor] or -math.huge) < 1 then
		return
	end
	lastUse[actor] = now
	busy[actor] = true
	local ok, failure = pcall(function()
		execute(actor, message)
		return true
	end)
	busy[actor] = nil
	if not ok then
		warn(`[AdminService] Reset command failed for {actor.UserId}: {tostring(failure)}`)
		notify(actor, "The reset could not be confirmed. Try again shortly.", "error")
	end
end

function AdminService.init()
	local command = Instance.new("TextChatCommand")
	command.Name = "OwnerResetStats"
	command.PrimaryAlias = "/resetstats"
	command.AutocompleteVisible = false
	local triggered = command.Triggered:Connect(trigger)
	command.Parent = TextChatService
	local leaving = Players.PlayerRemoving:Connect(function(player)
		pending[player], lastUse[player], busy[player] = nil, nil, nil
	end)
	game:BindToClose(function()
		triggered:Disconnect()
		leaving:Disconnect()
	end)
end

return AdminService
