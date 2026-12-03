--!strict
-- Studio-only chat cheats for testing. Never active in a live server: requires
-- RunService:IsStudio() AND the speaker's user id in Config.DEV_USER_IDS (or a Studio
-- test-client id <= 0). Type "/devhelp" in chat for the list.
--   /rich                 lots of every currency
--   /x 10000              multiply every currency you hold by 10000 (empty ones get 10000)
--   /give essence 1e15    also 5M, 2.5T, 1qd, 3e400 ...; currency "all" gives every currency
--   /asc 10               set ascensions        /unlockall   every zone + class
--   /galaxy 3 5           galaxy stage + level  /class demon /title starforged
--   /tp starfall_isle     teleport to a zone    /tree gal_core 10
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local DevService = require(script.Parent.DevService)

local DevChat = {}

local SUFFIXES: { [string]: number } = {
	k = 3,
	m = 6,
	b = 9,
	t = 12,
	qd = 15,
	qn = 18,
	sx = 21,
	sp = 24,
	oc = 27,
	no = 30,
	de = 33,
}

local HELP = "/rich · /x <n> · /give <currency|all> <amount> · /asc <n> · /unlockall · "
	.. "/galaxy <stage> <level> · /class <id> · /title <id> · /tree <node> <level> · /tp <zone>"

local connections: { [Player]: RBXScriptConnection } = {}

local function allowed(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	return player.UserId <= 0 or table.find(Config.DEV_USER_IDS, player.UserId) ~= nil
end

-- "1e15", "5M", "2.5t", "1qd", "3e400" -> BigNum (nil if not a positive amount)
local function parseAmount(text: string?): Types.BigNum?
	if not text then
		return nil
	end
	local lower = string.lower(text)
	local mantissa, exponent = string.match(lower, "^(%d*%.?%d+)e(%d+)$")
	if mantissa and exponent then
		local m, e = tonumber(mantissa), tonumber(exponent)
		return if m and e and m > 0 then BigNum.fromParts(m, e) else nil
	end
	local number, suffix = string.match(lower, "^(%d*%.?%d+)(%a*)$")
	local value = if number then tonumber(number) else nil
	if not value or value <= 0 then
		return nil
	end
	if suffix == "" then
		return BigNum.new(value)
	end
	local power = SUFFIXES[suffix :: string]
	return if power then BigNum.fromParts(value, power) else nil
end

local function currencyId(text: string?): Types.CurrencyId?
	if not text then
		return nil
	end
	local lower = string.lower(text)
	for _, def in Config.Currencies do
		if string.lower(def.id) == lower or string.lower(def.name) == lower then
			return def.id
		end
	end
	return nil
end

local function stateService(): typeof(require(script.Parent.StateService))
	return require(script.Parent.StateService)
end

local function reply(player: Player, text: string, kind: ("info" | "success" | "error")?)
	Net.event("Notify"):FireClient(player, { text = "[dev] " .. text, kind = kind or "info" })
end

local handlers: { [string]: (Player, { string }) -> (string, boolean) } = {}

handlers.devhelp = function()
	return HELP, true
end

handlers.rich = function(player)
	local state = stateService()
	for _, def in Config.Currencies do
		local amount = if def.id == "essence"
			then BigNum.fromParts(1, 30)
			else BigNum.fromParts(1, 9)
		state.addCurrency(player, def.id, amount)
	end
	return "+1e30 Essence and +1B of every other currency", true
end

handlers.x = function(player, args)
	local factor = tonumber(args[1] or "")
	if not factor or factor <= 1 or factor ~= factor or factor == math.huge then
		return "usage: /x <multiplier above 1>, e.g. /x 10000", false
	end
	local state = stateService()
	local data = state.get(player)
	if not data then
		return "your data is not loaded yet", false
	end
	for _, def in Config.Currencies do
		local current = data.currencies[def.id] or BigNum.zero()
		local target = if BigNum.isZero(current)
			then BigNum.new(factor)
			else BigNum.mulNum(current, factor)
		state.addCurrency(player, def.id, BigNum.sub(target, current))
	end
	return `every currency x{factor}`, true
end

handlers.give = function(player, args)
	local amount = parseAmount(args[2])
	if not amount then
		return "usage: /give <currency|all> <amount>, e.g. /give essence 1e15", false
	end
	local state = stateService()
	if string.lower(args[1] or "") == "all" then
		for _, def in Config.Currencies do
			state.addCurrency(player, def.id, amount)
		end
		return `+{BigNum.format(amount)} of every currency`, true
	end
	local id: Types.CurrencyId? = currencyId(args[1])
	if id == nil then
		return "unknown currency (try essence, shards, stardust, ... or all)", false
	end
	local chosen: Types.CurrencyId = id
	state.addCurrency(player, chosen, amount)
	return `+{BigNum.format(amount)} {chosen}`, true
end

-- thin wrappers over the existing Studio QA commands in DevService
local function forward(
	command: string,
	convert: (({ string }) -> { any })?
): (Player, { string }) -> (string, boolean)
	return function(player, args)
		local values = if convert then convert(args) else args
		local result = DevService.run(player, command, table.unpack(values))
		return `{command}: {result}`, result == "ok"
	end
end

local function numbers(args: { string }): { any }
	local out = {}
	for i, value in args do
		out[i] = tonumber(value) or value
	end
	return out
end

handlers.asc = forward("ascensions", numbers)
handlers.unlockall = forward("unlockAll")
handlers.galaxy = forward("galaxy", numbers)
handlers.class = forward("class")
handlers.title = forward("title")
handlers.tree = forward("tree", numbers)
handlers.tp = forward("teleport")

local function onChatted(player: Player, message: string)
	if string.sub(message, 1, 1) ~= "/" or not allowed(player) then
		return
	end
	local words = string.split(string.sub(message, 2), " ")
	local name = string.lower(table.remove(words, 1) or "")
	local handler = handlers[name]
	if not handler then
		return
	end
	local args = {}
	for _, word in words do
		if word ~= "" then
			table.insert(args, word)
		end
	end
	local ok, text, success = pcall(handler, player, args)
	if ok then
		reply(player, text, if success then "success" else "error")
	else
		reply(player, "error: " .. tostring(text), "error")
	end
end

local function watch(player: Player)
	if connections[player] then
		return
	end
	connections[player] = player.Chatted:Connect(function(message)
		onChatted(player, message)
	end)
end

-- TextChatService (the default chat): one TextChatCommand per alias; Triggered fires on the server.
local function registerTextCommands()
	local folder = Instance.new("Folder")
	folder.Name = "DevChatCommands"
	for name in handlers do
		local command = Instance.new("TextChatCommand")
		command.Name = "Dev_" .. name
		command.PrimaryAlias = "/" .. name
		command.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if player then
				onChatted(player, text)
			end
		end)
		command.Parent = folder
	end
	folder.Parent = TextChatService
end

function DevChat.init()
	if not RunService:IsStudio() then
		return
	end
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		registerTextCommands()
		return
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		local connection = connections[player]
		if connection then
			connection:Disconnect()
			connections[player] = nil
		end
	end)
end

function DevChat.start()
	if
		not RunService:IsStudio()
		or TextChatService.ChatVersion == Enum.ChatVersion.TextChatService
	then
		return
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return DevChat
