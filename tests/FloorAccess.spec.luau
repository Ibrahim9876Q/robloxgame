--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Modules = require("./SharedModules")

local function identity(module: unknown): unknown
	return module
end

local access = luau.load(fs.readFile("src/shared/FloorAccess.luau"), {
	environment = {
		script = { Parent = { Config = { Zones = Modules.Config.Zones } } },
		require = identity,
	},
})()
assert(access.entry(1).id == "pale_hollow")
assert(access.entry(2).id == "twilight_field" and access.entry(2).requirement.amount == 2)
assert(
	access.entry(3).id == "astral_field" and access.entry(3).requirement.kind == "transcendences"
)
assert(access.entry(4) == nil)

local players = {}
local root = {
	AssemblyLinearVelocity = roblox.Vector3.one,
	AssemblyAngularVelocity = roblox.Vector3.one,
	IsA = function(_, name: string)
		return name == "BasePart"
	end,
}
local spawn = { IsA = root.IsA, CFrame = roblox.CFrame.new(9, 20, 25) }
local moved = 0
local character = {
	FindFirstChildOfClass = function()
		return { Health = 100 }
	end,
	FindFirstChild = function()
		return root
	end,
	IsDescendantOf = function()
		return true
	end,
	PivotTo = function(_, frame: CFrame)
		assert(frame == spawn.CFrame + roblox.Vector3.yAxis * 3)
		moved += 1
	end,
}
local player = { Parent = players, Character = character }
local data = Modules.ProfileSchema.new(0)
local notices: { string } = {}
local riding = false
local dropped = 0
local service = luau.load(fs.readFile("src/server/Systems/TeleportService.luau"), {
	environment = {
		game = {
			GetService = function(_, name: string)
				return if name == "Players"
					then players
					else {
						Shared = {
							FloorAccess = access,
							Net = {
								event = function()
									return {
										FireClient = function(_, recipient, notice)
											assert(recipient == player)
											table.insert(notices, notice.text)
										end,
									}
								end,
							},
						},
					}
			end,
		},
		script = {
			Parent = {
				FloorLift = {
					isRiding = function()
						return riding
					end,
				},
				MoonService = {
					dropCargo = function()
						dropped += 1
					end,
				},
				StateService = {
					get = function()
						return data
					end,
				},
			},
		},
		workspace = {
			FindFirstChild = function()
				return {
					FindFirstChild = function()
						return {
							FindFirstChild = function()
								return spawn
							end,
						}
					end,
				}
			end,
		},
		Vector3 = roblox.Vector3,
		require = identity,
	},
})()

data.zones.starfall_isle = true
assert(
	not service.teleport(player, "starfall_isle")
		and notices[#notices]:find("2 Ascensions", 1, true)
)
data.zones.twilight_field = true
assert(
	not service.teleport(player, "lunar_crater") and notices[#notices]:find("Lunar Crater", 1, true)
)
assert(
	not service.teleport(player, "astral_field")
		and notices[#notices]:find("Transcendence", 1, true)
)
assert(not service.teleport(player, "invalid-zone"))
riding = true
assert(not service.teleport(player, "twilight_field"))
riding = false
assert(moved == 0 and dropped == 0)
assert(service.teleport(player, "starfall_isle") and moved == 1 and dropped == 1)
assert(
	root.AssemblyLinearVelocity == roblox.Vector3.zero
		and root.AssemblyAngularVelocity == roblox.Vector3.zero
)
data.zones.astral_field = true
assert(service.teleport(player, "astral_field") and moved == 2)

local stopAttributes = {
	From = 1,
	To = 2,
	FromCFrame = roblox.CFrame.new(0, 4, 0),
	ToCFrame = roblox.CFrame.new(0, 224, 14),
	ReturnCFrame = roblox.CFrame.new(0, 4, 14),
}
local trigger = {
	CFrame = stopAttributes.FromCFrame,
	Size = roblox.Vector3.new(11, 8, 16),
	IsA = root.IsA,
	GetAttribute = function(_, name: string)
		return stopAttributes[name]
	end,
}
local liftRoot = {
	CFrame = trigger.CFrame,
	Position = trigger.CFrame.Position,
	Anchored = false,
	IsA = root.IsA,
}
local humanoid = { Health = 100 }
local rider = {
	FindFirstChild = function()
		return liftRoot
	end,
	FindFirstChildOfClass = function()
		return humanoid
	end,
}
liftRoot.Parent = rider
local liftPlayer = { Character = rider }
local heartbeat
local function connection()
	return { Disconnect = function() end }
end
local lift = luau.load(fs.readFile("src/server/Systems/FloorLift.luau"), {
	environment = {
		game = {
			GetService = function(_, name: string)
				if name == "Players" then
					return {
						PlayerRemoving = { Connect = connection },
						GetPlayers = function()
							return { liftPlayer }
						end,
					}
				elseif name == "RunService" then
					return {
						Heartbeat = {
							Connect = function(_, handler)
								heartbeat = handler
								return connection()
							end,
						},
					}
				elseif name == "TweenService" then
					return {
						GetValue = function(_, fraction)
							return fraction
						end,
					}
				end
				return {
					Shared = {
						FloorAccess = access,
						Net = {
							event = function()
								return {
									FireClient = function(_, _, notice)
										table.insert(notices, notice.text)
									end,
								}
							end,
						},
					},
				}
			end,
		},
		script = {
			Parent = { StateService = {
				get = function()
					return data
				end,
			} },
			Destroying = { Once = function() end },
		},
		workspace = {
			WaitForChild = function()
				return {
					WaitForChild = function()
						return {
							GetChildren = function()
								return { trigger }
							end,
						}
					end,
				}
			end,
		},
		CFrame = roblox.CFrame,
		Vector3 = roblox.Vector3,
		Enum = roblox.Enum,
		require = identity,
	},
})()
lift.start()
local frame = assert(heartbeat)
data.zones.twilight_field = nil
frame(0.1)
assert(not lift.isRiding(liftPlayer) and liftRoot.CFrame == stopAttributes.ReturnCFrame)
assert(notices[#notices]:find("2 Ascensions", 1, true))
data.zones.twilight_field = true
liftRoot.CFrame = trigger.CFrame
frame(0.1)
assert(lift.isRiding(liftPlayer) and liftRoot.Anchored)
for _ = 1, 20 do
	frame(0.1)
	liftRoot.Position = liftRoot.CFrame.Position
end
assert(not lift.isRiding(liftPlayer) and not liftRoot.Anchored)
assert(liftRoot.CFrame == stopAttributes.ToCFrame)
print("FloorAccess: floor milestones, saved district unlocks, lift entry and server arrival passed")
