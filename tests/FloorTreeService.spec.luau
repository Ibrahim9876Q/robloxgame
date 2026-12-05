--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Modules = require("./SharedModules")
local Types = require("../src/shared/Types")

local B, C = Modules.BigNum, Modules.Config
local ESSENCE: Types.CurrencyId = "essence"
local STARDUST: Types.CurrencyId = "stardust"
local data = Modules.ProfileSchema.new(0)
data.zones.starfall_isle = true
data.currencies[ESSENCE] = B.new(1e20)
data.currencies[STARDUST] = B.new(1e10)

local function disconnectable()
	return { Disconnect = function() end }
end

local players = { PlayerRemoving = { Connect = disconnectable } }
local player = { Character = {}, Parent = players }
local time = 0
local purchases = 0
type Buy = (typeof(player), string, string) -> ()
local handler: Buy? = nil
local events: { [string]: unknown } = {
	BuyTreeNode = {
		OnServerEvent = {
			Connect = function(_self: unknown, callback: Buy)
				handler = callback
				return disconnectable()
			end,
		},
	},
	BuyAscensionNode = { OnServerEvent = { Connect = disconnectable } },
	TreeNodeBought = {
		FireClient = function()
			purchases += 1
		end,
	},
}
local net = {
	event = function(name: string)
		return events[name]
	end,
}
local state = {
	get = function()
		return data
	end,
	mutate = function(_player: unknown, mutation: (Types.PlayerData) -> ())
		mutation(data)
	end,
}
local root = { Position = roblox.Vector3.zero }
local alive = true
local energy = {
	getRoot = function()
		return if alive then root else nil
	end,
}
local frame = roblox.CFrame.new(45, 3, -15) * roblox.CFrame.Angles(0, math.pi / 3, 0)
local anchor = {
	Position = frame.Position,
	CFrame = frame,
	IsA = function(_self: unknown, class: string)
		return class == "BasePart"
	end,
}
local activeAnchor = false
local trees = {
	FindFirstChild = function(_self: unknown, name: string)
		return if activeAnchor and name == "galaxy" then anchor else nil
	end,
}
local services: { [string]: unknown } = {
	Players = players,
	ReplicatedStorage = {
		Shared = {
			Util = { BigNum = B },
			Config = C,
			Net = net,
			TreePurchase = Modules.TreePurchase,
			Types = Types,
		},
	},
}
local service = luau.load(fs.readFile("src/server/Systems/TreeService.luau"), {
	debugName = "TreeService",
	environment = {
		game = {
			GetService = function(_self: unknown, name: string)
				return services[name]
			end,
			BindToClose = function() end,
		},
		workspace = {
			WaitForChild = function()
				return {
					WaitForChild = function()
						return trees
					end,
				}
			end,
		},
		script = { Parent = { StateService = state, EnergyService = energy } },
		os = {
			clock = function()
				return time
			end,
		},
		require = function(module: unknown)
			return module
		end,
	},
})()
service.init()
service.start()

local function buy(id: string)
	time += 1
	assert(handler)(player, id, "one")
end
local function assertNoPurchase(id: string)
	local essence, stardust = data.currencies[ESSENCE], data.currencies[STARDUST]
	buy(id)
	assert(data.trees[id] == nil and purchases == 0)
	assert(B.eq(data.currencies[ESSENCE], essence) and B.eq(data.currencies[STARDUST], stardust))
end

root.Position = frame.Position
assertNoPurchase("gal_core") -- Missing server anchor.
activeAnchor = true
alive = false
assertNoPurchase("gal_core")
alive = true
root.Position = frame:PointToWorldSpace(roblox.Vector3.new(5, 150, 0))
assertNoPurchase("gal_core")
root.Position = frame:PointToWorldSpace(roblox.Vector3.new(C.Space.TREE_BUY_RANGE + 1, 3, 0))
assertNoPurchase("gal_core")

root.Position = frame.Position
buy("gal_core")
assert(data.trees.gal_core == 1 and purchases == 1)

-- Row six is 72 studs from the entrance anchor. Standing on its tile remains valid.
data.galaxy.stage = 5
data.trees.gal_filament = 1
for _, node in C.Trees do
	if node.id == "gal_web" then
		for _, cost in node.costs do
			data.currencies[cost.currency] = B.new(cost.base * 2)
		end
		root.Position = frame:PointToWorldSpace(
			roblox.Vector3.new(0, 3, -node.grid.Y * C.Space.TREE_TILE_SPACING.Y)
		)
	end
end
buy("gal_web")
assert(data.trees.gal_web == 1 and purchases == 2)
print("Floor trees: purchase range and wallet protection passed")
