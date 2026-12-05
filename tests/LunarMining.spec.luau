--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Modules = require("./SharedModules")
local Config = Modules.Config
local B = Modules.BigNum
local Space = Config.Space
local nodes = {}
local function anchor(position: Vector3)
	return {
		CFrame = roblox.CFrame.new(position),
		Position = position,
		Size = roblox.Vector3.zero,
		IsA = function(_, class: string)
			return class == "BasePart"
		end,
	}
end
for id = 1, Space.MOON_NODE_COUNT do
	nodes["Node" .. id] = anchor(roblox.Vector3.xAxis * (id * 3))
end
local refinery = anchor(roblox.Vector3.xAxis * 75)
nodes.Refinery = refinery
local function folder(children)
	return {
		WaitForChild = function(_, name: string)
			return assert(children[name], name)
		end,
	}
end
local world = folder({
	Moon = folder(nodes),
	Zones = folder({ lunar_crater = anchor(roblox.Vector3.zero) }),
})

local pickup
local deposit
local carried = 0
local now = 0
local alive = true
local function connection()
	return { Disconnect = function() end }
end
local root = { Position = roblox.Vector3.zero }
local player = { Character = {}, Parent = {} }
local data = Modules.ProfileSchema.new(0)
local stats = Modules.Stats.compute(data)
local events = {
	MineNode = {
		OnServerEvent = {
			Connect = function(_, handler)
				pickup = handler
				return connection()
			end,
		},
	},
	MoonNodes = {
		FireClient = function(_, recipient, _, count: number)
			assert(recipient == player)
			carried = count
		end,
	},
	ActivityGain = { FireClient = function() end },
	Notify = { FireClient = function() end },
}
local players = player.Parent
players.GetPlayers = function()
	return { player }
end
players.PlayerRemoving = { Connect = connection }
local service = luau.load(fs.readFile("src/server/Systems/MoonService.luau"), {
	environment = {
		game = {
			GetService = function(_, name: string)
				return if name == "Players"
					then players
					else {
						Shared = {
							Util = { BigNum = B },
							Config = Config,
							Net = {
								event = function(name: string)
									return assert(events[name])
								end,
							},
						},
					}
			end,
		},
		script = {
			Parent = {
				StateService = {
					get = function()
						return data
					end,
					getStats = function()
						return stats
					end,
					mutate = function(_, mutation)
						mutation(data)
					end,
				},
				EnergyService = {
					getRoot = function()
						return if alive then root else nil
					end,
					isInsideRegion = function(position: Vector3)
						return position.X < 100
					end,
				},
				ActivityRequirements = { notify = function() end },
			},
			Destroying = { Once = function() end },
		},
		Instance = {
			new = function(class: string)
				assert(class == "ProximityPrompt")
				return {
					Triggered = {
						Connect = function(_, handler)
							deposit = handler
							return connection()
						end,
					},
				}
			end,
		},
		workspace = folder({ World = world }),
		Vector3 = roblox.Vector3,
		os = {
			clock = function()
				return now
			end,
		},
		task = { wait = coroutine.yield },
		require = function(module: unknown)
			return module
		end,
	},
})()
local loop = coroutine.create(service.start)
local function tick()
	local ok, reason = coroutine.resume(loop)
	assert(ok, tostring(reason))
end
local function pick(id: number, position: Vector3)
	now += 1
	root.Position = position
	assert(pickup)(player, id)
end
local function refine(position: Vector3)
	now += 1
	root.Position = position
	assert(deposit)(player)
end

tick()
tick()
pick(1, nodes.Node1.Position)
assert(carried == 0, "Locked Lunar Crater must not issue ore")
data.zones.lunar_crater = true
tick()
pick(1, refinery.Position)
assert(carried == 0, "Out-of-range nodes must not issue ore")
pick(1, nodes.Node1.Position)
pick(1, nodes.Node1.Position)
assert(carried == 1 and data.currencies.moonstone.m == 0, "Picking ore must not mint Moonstone")
for id = 2, Space.MOON_CARRY_CAPACITY + 1 do
	pick(id, nodes["Node" .. id].Position)
end
assert(carried == Space.MOON_CARRY_CAPACITY, "Cannot exceed carry capacity")
refine(nodes.Node1.Position)
assert(carried == Space.MOON_CARRY_CAPACITY, "Cannot deposit from the field")
refine(refinery.Position)
local expected =
	B.mulNum(stats.space.moonstonePerHit, Space.MOON_CARRY_CAPACITY * Space.MOON_ORE_GRADE)
assert(carried == 0 and B.eq(data.currencies.moonstone, expected))
assert(data.counters.nodesMined == Space.MOON_CARRY_CAPACITY)
refine(refinery.Position)
assert(B.eq(data.currencies.moonstone, expected), "Deposits cannot repeat")

now += Space.MOON_NODE_RESPAWN
tick()
pick(1, nodes.Node1.Position)
assert(carried == 1)
service.dropCargo(player)
assert(carried == 0, "Successful travel drops pending ore")
pick(2, nodes.Node2.Position)
assert(carried == 1)
alive = false
tick()
assert(carried == 0 and B.eq(data.currencies.moonstone, expected), "Death drops unrefined ore only")
print("LunarMining: unlock, proximity, capacity, refinery, respawn and ore cleanup passed")
