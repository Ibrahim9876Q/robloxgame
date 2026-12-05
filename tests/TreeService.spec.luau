--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

local B, C, F, Schema = Modules.BigNum, Modules.Config, Modules.Formulas, Modules.ProfileSchema

local function load(path: string, environment: { [string]: unknown })
	environment.require = function(value: unknown)
		return value
	end
	return luau.load(fs.readFile(path), { debugName = path, environment = environment })()
end

local shared = {
	Config = table.clone(C),
	Formulas = F,
	Types = Types,
	Util = { BigNum = B },
}
shared.FloorAccess = load("src/shared/FloorAccess.luau", { script = { Parent = shared } })
local tree = load("src/shared/Config/AscensionTree.luau", {
	script = { Parent = { EssenceTiers = C.EssenceTiers, Parent = shared } },
})
shared.Config.AscensionTree = tree
shared.TreePurchase = load("src/shared/TreePurchase.luau", { script = { Parent = shared } })

local data = Schema.new(0)
local buyers: { [string]: number } = {}
local positions: { [string]: boolean } = {}
local roots = 0
for _, node in tree.nodes do
	assert(tree.byId[node.id] == node and not buyers[node.id])
	assert(node.cost.amount > 0 and node.cost.amount < math.huge)
	local position = string.format("%d:%d", node.column, node.row)
	assert(not positions[position])
	positions[position] = true
	buyers[node.id] = node.requiresAscensions
	if #node.parents == 0 then
		assert(node.requiresAscensions == 1)
		roots += 1
	end
	for _, id in node.parents do
		assert(buyers[id] and buyers[id] <= node.requiresAscensions)
	end
end
assert(roots == 1)

local function disconnectable()
	return { Disconnect = function() end }
end

local players = { PlayerRemoving = { Connect = disconnectable } }
local player = { Parent = players }
local time = 0
local purchases = 0
local writes = 0
local closing = false
local loaded = true
type Buy = (typeof(player), ...unknown) -> ()
local handler: Buy? = nil
local events: { [string]: unknown } = {
	BuyTreeNode = { OnServerEvent = { Connect = disconnectable } },
	BuyAscensionNode = {
		OnServerEvent = {
			Connect = function(_: unknown, callback: Buy)
				handler = callback
				return disconnectable()
			end,
		},
	},
	TreeNodeBought = {
		FireClient = function(
			_: unknown,
			target: typeof(player),
			result: { id: string, newLevel: number }
		)
			assert(target == player and data.ascensionTree[result.id] and result.newLevel == 1)
			purchases += 1
		end,
	},
}
shared.Net = {
	event = function(name: string)
		return events[name]
	end,
}
local state = {
	get = function(target: typeof(player))
		return if target == player and loaded then data else nil
	end,
	mutate = function(target: typeof(player), mutation: (Types.ProfileData) -> ())
		assert(target == player and loaded)
		if not closing then
			mutation(data)
			writes += 1
		end
	end,
}
local services = { Players = players, ReplicatedStorage = { Shared = shared } }
local service = load("src/server/Systems/TreeService.luau", {
	game = {
		GetService = function(_: unknown, name: string)
			return services[name]
		end,
		BindToClose = function() end,
	},
	workspace = {
		WaitForChild = function()
			return { WaitForChild = function() end }
		end,
	},
	script = { Parent = { StateService = state, EnergyService = {} } },
	os = {
		clock = function()
			return time
		end,
	},
})
service.init()
service.start()

local function buy(...: unknown)
	time += 1
	assert(handler)(player, ...)
end

local root = tree.byId.essence_seed
data.currencies.essence = B.new(root.cost.amount)
buy(root.id)
assert(purchases == 0, "The root requires one Ascension")
data.ascensions = 1
buy("gal_core")
buy({})
buy(root.id, "one")
buy(root.id, nil)
assert(purchases == 0 and B.eq(data.currencies.essence, B.new(root.cost.amount)))
data.currencies.essence = B.sub(B.new(root.cost.amount), B.one())
buy(root.id)
assert(purchases == 0, "Exact server price is required")
data.currencies.essence = B.new(root.cost.amount)
loaded = false
buy(root.id)
loaded = true
closing = true
buy(root.id)
assert(purchases == 0 and writes == 0)
closing = false
buy(root.id)
assert(purchases == 1 and writes == 1 and B.isZero(data.currencies.essence))

local keep = tree.byId.keep_rebirth
data.currencies.shards = B.new(keep.cost.amount)
buy(keep.id)
assert(purchases == 1, "Floor 1 retention requires the Floor 2 gate")
data.ascensions = shared.FloorAccess.entry(2).requirement.amount
data.ascensionTree[root.id] = nil
buy(keep.id)
assert(purchases == 1, "The parent must be owned")
data.ascensionTree[root.id] = true
for _ = 1, 5 do
	assert(handler)(player, "unknown")
end
assert(handler)(player, keep.id)
assert(purchases == 1, "Malformed and unknown requests count toward the rate limit")
buy(keep.id)
assert(purchases == 2 and data.ascensionTree[keep.id] and B.isZero(data.currencies.shards))
buy(keep.id)
assert(purchases == 2, "Each node is purchased once")

local autoEssence = tree.byId.auto_essence
data.currencies.essence = B.new(autoEssence.cost.amount)
buy(autoEssence.id)
local energy = tree.byId.auto_energy
data.currencies.energy = B.new(energy.cost.amount)
data.ascensions = energy.requiresAscensions
buy(energy.id)
assert(purchases == 3, "Ascensions alone do not grant access to the Transcendence floor")
data.transcendences = shared.FloorAccess.entry(3).requirement.amount
data.ascensions = 0
buy(energy.id)
assert(purchases == 4 and B.isZero(data.currencies.energy))
local aether = tree.byId.auto_aether
data.currencies.aether = B.new(aether.cost.amount)
data.ascensions = aether.requiresAscensions - 1
buy(aether.id)
assert(purchases == 4, "Final floor automation requires the highest Ascension tier")
data.ascensions += 1
buy(aether.id)
assert(purchases == 5 and B.isZero(data.currencies.aether))

local stop: (() -> ())? = nil
local waits = 0
players.GetPlayers = function()
	return { player }
end
local farm = load("src/server/Systems/AutoFarmService.luau", {
	game = {
		GetService = function(_: unknown, name: string)
			return services[name]
		end,
		BindToClose = function(_: unknown, callback: () -> ())
			stop = callback
		end,
	},
	script = { Parent = { StateService = state } },
	task = {
		wait = function(seconds: number)
			assert(seconds == 1)
			waits += 1
			if waits > 1 then
				assert(stop)()
			end
		end,
	},
})
farm.init()
data.ascensions = 0
farm.start()
local essenceGain = B.new(root.effect.perSecond + autoEssence.effect.perSecond)
assert(writes == 6, "One write covers the entire online tick")
assert(B.eq(data.currencies.essence, essenceGain))
assert(B.eq(data.essenceThisAscension, essenceGain) and B.eq(data.essenceLifetime, essenceGain))
assert(B.eq(data.currencies.energy, B.new(energy.effect.perSecond)))
assert(B.eq(data.currencies.aether, B.new(aether.effect.perSecond)))
assert(B.isZero(data.currencies.stardust))

local legacy = Schema.new(0)
legacy.schemaVersion = 8
legacy.trees = { gal_core = 3, gal_web = 1, lunar_core = 0 }
legacy.currencies.essence = B.new(999)
legacy.rebirths = 17
legacy.rebirthsLifetime = 25
legacy.upgrades.asc_essence = 3
local expected = table.clone(legacy.currencies)
local migrated = assert(Schema.migrate(legacy))
assert(migrated.schemaVersion == 9 and not next(migrated.ascensionTree))
assert(migrated.trees.gal_core == 3 and migrated.trees.gal_web == 1, "Floor tree levels are kept")
assert(legacy.trees.gal_core == 3 and B.eq(legacy.currencies.essence, B.new(999)))
assert(migrated.rebirths == 17 and migrated.rebirthsLifetime == 25)
assert(migrated.upgrades.asc_essence == 3)
migrated.ascensionTree[root.id] = true
local snapshot = Schema.snapshot(migrated, 1)
migrated.ascensionTree[root.id] = nil
local reloaded = assert(Schema.migrate(snapshot))
assert(reloaded.ascensionTree[root.id] and Schema.clientData(reloaded).ascensionTree[root.id])
for _, currency in C.Currencies do
	assert(B.eq(reloaded.currencies[currency.id], expected[currency.id]), currency.id)
end

print("Ascension Tree gates, remote purchases, online income, and floor tree levels kept on migration passed")
