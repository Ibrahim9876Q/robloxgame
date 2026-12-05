--!strict

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function signal()
	local listener: ((...unknown) -> ())? = nil
	return {
		Connect = function(_, callback)
			listener = callback
			return {
				Disconnect = function()
					listener = nil
				end,
			}
		end,
		Fire = function(_, ...)
			if listener then
				listener(...)
			end
		end,
	}
end

local source = signal()
local command = { Triggered = source }
local players = { PlayerRemoving = signal() }
local owner = { UserId = 1, Name = "Owner", Parent = players }
local allowedNonOwner = { UserId = 2, Name = "Petal", Parent = players }
local other = { UserId = 3, Name = "Pale", Parent = players }
local present = { owner, allowedNonOwner, other }
local resetIds: { number } = {}
local forgotten: { number } = {}
local replies: { string } = {}
local gameOwner = 1
local now = 100
local service = {
	Players = {
		PlayerRemoving = players.PlayerRemoving,
		GetPlayerByUserId = function(_, id)
			return present[id]
		end,
		GetPlayers = function()
			return present
		end,
		GetUserIdFromNameAsync = function(_, name)
			assert(name == "Offline")
			return 7
		end,
	},
	GroupService = {
		GetGroupInfoAsync = function()
			return { Owner = { Id = gameOwner } }
		end,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
	},
	TextChatService = {},
	HttpService = {
		GenerateGUID = function()
			return "deadbeef-0000"
		end,
	},
	ReplicatedStorage = {
		Shared = {
			Config = { DEV_USER_IDS = { 1, 2 } },
			Net = {
				event = function()
					return {
						FireClient = function(_, player, payload)
							assert(player == owner or player == allowedNonOwner)
							table.insert(replies, payload.text)
						end,
					}
				end,
			},
		},
	},
}
players = service.Players
for _, player in present do
	player.Parent = players
end
local env = {
	require = function(module)
		return module
	end,
	game = {
		CreatorType = "Group",
		CreatorId = 8,
		GetService = function(_, name)
			return service[name]
		end,
		BindToClose = function() end,
	},
	Enum = { CreatorType = { User = "User" } },
	Instance = {
		new = function()
			return command
		end,
	},
	script = {
		Parent = {
			DataService = {
				resetProfile = function(id)
					table.insert(resetIds, id)
					return true
				end,
			},
			Leaderboards = {
				forget = function(id)
					table.insert(forgotten, id)
				end,
			},
		},
	},
	os = {
		clock = function()
			return now
		end,
	},
}
local admin =
	luau.load(fs.readFile("src/server/Systems/AdminService.luau"), { environment = env })()
admin.init()
assert(command.PrimaryAlias == "/resetstats")
local function say(id: number, message: string, elapsed: number?)
	now += elapsed or 2
	source:Fire({ UserId = id }, message)
end

say(2, "/resetstats me")
say(3, "/resetstats me")
assert(
	#replies == 0 and #resetIds == 0,
	"Neither a guest nor another allowlisted user is the owner"
)

say(1, "/resetstats petal")
assert(#resetIds == 0 and string.find(replies[1], "@Petal", 1, true))
say(2, "/resetstats confirm deadbeef", 0)
assert(#resetIds == 0)
say(1, "/resetstats confirm deadbeef", 0)
assert(#resetIds == 0, "Commands are rate-limited")
say(1, "/resetstats confirm wrong")
say(1, "/resetstats confirm deadbeef")
assert(#resetIds == 0, "A wrong confirmation consumes the request")

say(1, "/resetstats me")
say(1, "/resetstats confirm deadbeef", 46)
assert(#resetIds == 0, "An expired reset never executes")

say(1, "/resetstats Offline")
gameOwner = 2
say(1, "/resetstats confirm deadbeef")
assert(#resetIds == 0, "Ownership is rechecked at confirmation")
gameOwner = 1
say(1, "/resetstats Offline")
say(1, "/resetstats confirm deadbeef")
say(1, "/resetstats confirm deadbeef")
assert(
	#resetIds == 1 and resetIds[1] == 7 and forgotten[1] == 7,
	"The offline target is bound to one confirmation"
)

print("Owner reset: server authorization, rate limit, expiry, and one-time target binding passed")
