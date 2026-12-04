--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

type Result = { titleId: string, isNew: boolean, auto: boolean }
type Notification = {
	kind: string,
	titleAnnouncement: {
		userId: number,
		playerName: string,
		titleId: string,
		titleName: string,
		odds: number,
	}?,
}

local data = Modules.ProfileSchema.new(0)
local studio, closing = true, false
local attributes: { [string]: string | number } = { TitleSlotCount = 2 }
local player = {
	UserId = 42,
	DisplayName = "Shrine Tester",
	GetAttribute = function(_self: unknown, name: string)
		return attributes[name]
	end,
	SetAttribute = function(_self: unknown, name: string, value: string?)
		attributes[name] = value
	end,
}
local state = {
	get = function()
		return data
	end,
	mutate = function(_player: unknown, mutation: (Types.PlayerData) -> ())
		if not closing then
			mutation(data)
		end
	end,
}
local results: { Result } = {}
local broadcasts: { Notification } = {}
local events: { [string]: unknown } = {
	TitleRolled = {
		FireClient = function(_self: unknown, recipient: unknown, result: Result)
			assert(recipient == player and (data.titles[result.titleId] or 0) > 0)
			table.insert(results, result)
		end,
	},
	Notify = {
		FireAllClients = function(_self: unknown, notification: Notification)
			table.insert(broadcasts, notification)
		end,
	},
}
local services: { [string]: unknown } = {
	RunService = {
		IsStudio = function()
			return studio
		end,
	},
	ReplicatedStorage = {
		Shared = {
			Util = { BigNum = Modules.BigNum },
			Config = Modules.Config,
			Formulas = Modules.Formulas,
			Net = {
				event = function(name: string)
					return events[name]
				end,
			},
			TitleRanks = Modules.TitleRanks,
			Types = Types,
		},
	},
}

local titleService = luau.load(fs.readFile("src/server/Systems/TitleService.luau"), {
	debugName = "TitleService",
	environment = {
		game = {
			GetService = function(_self: unknown, name: string)
				return services[name]
			end,
		},
		Random = {
			new = function()
				return {}
			end,
		},
		script = { Parent = { StateService = state } },
		require = function(module: unknown)
			return module
		end,
	},
})() :: { studioRoll: (typeof(player), string, boolean) -> boolean }

assert(not titleService.studioRoll(player, "unknown_title", false))
assert(titleService.studioRoll(player, "eclipse", false))
assert(#broadcasts == 1 and broadcasts[1].kind == "rare" and not broadcasts[1].titleAnnouncement)
assert(titleService.studioRoll(player, "celestial_crown", false))
assert(assert(broadcasts[2].titleAnnouncement).odds == 1_500_000)
assert(titleService.studioRoll(player, "the_absolute", true))
assert(data.equippedTitle == "the_absolute" and data.bestTitleRank == 22)
assert(attributes.TitleSecondary == "eclipse", "Existing second title should stay equipped")
local announcement = assert(broadcasts[3].titleAnnouncement)
assert(announcement.titleId == "the_absolute" and announcement.titleName == "The Absolute")
assert(announcement.userId == player.UserId and announcement.playerName == player.DisplayName)
assert(announcement.odds == 10_000_000_000 and results[3].auto and results[3].isNew)
assert(titleService.studioRoll(player, "the_absolute", true))
assert(data.titleRolls == 4 and data.titles.the_absolute == 2 and not results[4].isNew)

closing = true
assert(not titleService.studioRoll(player, "genesis", false))
closing = false
studio = false
assert(not titleService.studioRoll(player, "genesis", false))
assert(data.titleRolls == 4 and #results == 4 and #broadcasts == 4)

print(
	"TitleService: award before reveal, same-server payload, duplicates, and Studio gating passed"
)
