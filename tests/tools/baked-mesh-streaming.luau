--!strict

local fs = require("@lune/fs")
local r = require("@lune/roblox")

local function harness(mobile: boolean)
	local world = {
		GetAttribute = function()
			return "Mesh"
		end,
	}
	local instances, active, jobs, loaded, destroyed = {}, {}, {}, {}, {}
	local added, removed = {}, {}
	local connections = 0

	local function signal(subscribers, tag: string)
		return {
			Connect = function(_, callback)
				subscribers[tag] = callback
				connections += 1
				return {
					Disconnect = function()
						subscribers[tag] = nil
						connections -= 1
					end,
				}
			end,
		}
	end

	local collection = {
		GetInstanceAddedSignal = function(_, tag)
			return signal(added, tag)
		end,
		GetInstanceRemovedSignal = function(_, tag)
			return signal(removed, tag)
		end,
		GetTagged = function(_, tag)
			return instances[tag] or {}
		end,
	}
	local presentation = {}
	function presentation.load(key: string)
		table.insert(loaded, key)
		if key:find("blocked", 1, true) then
			return nil
		end
		return {
			Destroy = function()
				destroyed[key] = (destroyed[key] or 0) + 1
			end,
		}
	end
	function presentation.attach(anchor, _, template)
		assert(active[anchor] == nil)
		active[anchor] = if template then "mesh" else "primitive"
		return {
			Destroy = function()
				active[anchor] = nil
			end,
		}, nil
	end

	local globals = getfenv()
	local source = assert(loadstring(fs.readFile("src/client/Mesh/Hydrator.luau"), "=Hydrator"))
	local placement = { tag = "BakedMeshVisual" }
	local motion = {
		floor = function(y)
			return math.floor(y / 220 + 0.5) + 1
		end,
	}
	setfenv(
		source,
		setmetatable({
			script = { Parent = { Presentation = presentation } },
			game = {
				GetService = function(_, name)
					if name == "CollectionService" then
						return collection
					end
					assert(name == "ReplicatedStorage")
					return {
						Shared = {
							Mesh = { BakedPlacement = placement },
							Effects = { Motion = motion },
						},
					}
				end,
			},
			require = function(module)
				return module
			end,
			task = {
				defer = function(job)
					table.insert(jobs, job)
				end,
			},
		}, {
			__index = function(_, key)
				return r[key] or globals[key]
			end,
		})
	)

	local update, stop = source().watch(world, mobile)
	return {
		active = active,
		loaded = loaded,
		destroyed = destroyed,
		update = update,
		stop = function()
			stop()
			assert(connections == 0 and next(active) == nil)
		end,
		flush = function()
			for _, job in jobs do
				job()
			end
			table.clear(jobs)
		end,
		place = function(key: string, x: number, floor: number, proxy: boolean?)
			local part = {
				Parent = world,
				Position = r.Vector3.new(x, (floor - 1) * 220, 0),
				Transparency = 1,
				IsA = function(_, className)
					return className == "BasePart"
				end,
				IsDescendantOf = function(_, parent)
					return parent == world
				end,
				GetAttribute = function(_, attribute)
					return if attribute == "BakedMesh"
						then key
						elseif attribute == "Floor" then floor
						else nil
				end,
			}
			local tag = if proxy then "BakedMapFallback" else "BakedMeshVisual"
			added[tag](part)
			return part
		end,
		remove = function(part)
			removed.BakedMeshVisual(part)
		end,
	}
end

local desktop = harness(false)
local tree = desktop.place("trees/blossom", 295, 1)
local secondTree = desktop.place("trees/blossom", 276, 1)
local stone = desktop.place("propkit/blocked", 18, 1)
local outside = desktop.place("trees/distant", 335, 1)
local cliff = desktop.place("map/floor1_surface01", 900, 1)
local summit = desktop.place("map/floor2_surface_blocked", 900, 2)
local proxy1 = desktop.place("", 400, 1, true)
local proxy2 = desktop.place("", 400, 2, true)

desktop.update(r.Vector3.zero)
assert(proxy1.Transparency == 0 and proxy2.Transparency == 1)
assert(desktop.active[tree] == "primitive" and desktop.active[outside] == nil)
desktop.flush()
assert(desktop.loaded[1] == "map/floor1_surface01" and #desktop.loaded == 3)
assert(desktop.active[tree] == "mesh" and desktop.active[secondTree] == "mesh")
assert(
	desktop.active[stone] == "primitive"
		and desktop.active[cliff] == "mesh"
		and proxy1.Transparency == 1
)
desktop.update(r.Vector3.new(-20, 0, 0))
assert(desktop.active[tree] == "mesh", "A hydrated crown flickered at the enter radius")
desktop.remove(secondTree)
assert(not desktop.active[secondTree] and not desktop.destroyed["trees/blossom"])
desktop.update(r.Vector3.new(-70, 0, 0))
assert(not desktop.active[tree] and desktop.destroyed["trees/blossom"] == 1)
desktop.update(r.Vector3.new(0, 220, 0))
desktop.flush()
assert(not desktop.active[cliff] and desktop.destroyed["map/floor1_surface01"] == 1)
assert(desktop.active[summit] == nil and proxy2.Transparency == 0)
assert(proxy1.Transparency == 1 and desktop.active[stone] == nil)
desktop.stop()
assert(proxy2.Transparency == 1)

local phone = harness(true)
local phoneFar = phone.place("trees/phoneFar", 245, 1)
local near = {}
for i = 1, 18 do
	near[i] = phone.place("propkit/item" .. i, i * 8, 1)
end
phone.update(r.Vector3.zero)
phone.flush()
assert(#phone.loaded == 16 and phone.active[phoneFar] == nil)
assert(phone.active[near[1]] == "mesh" and phone.active[near[18]] == "primitive")
phone.update(r.Vector3.new(0, 440, 0))
assert(next(phone.active) == nil and phone.destroyed["propkit/item1"] == 1)
phone.stop()

local traveler = harness(false)
local queued = traveler.place("trees/neverVisible", 10, 1)
traveler.update(r.Vector3.zero)
traveler.update(r.Vector3.new(0, 220, 0))
traveler.flush()
assert(
	traveler.active[queued] == nil and #traveler.loaded == 0,
	"A stale queue job baked after teleporting"
)
traveler.stop()

local presentationSource =
	assert(loadstring(fs.readFile("src/client/Mesh/Presentation.luau"), "=Presentation"))
local globals = getfenv()
setfenv(
	presentationSource,
	setmetatable({
		game = {
			GetService = function(_, name)
				if name == "CollectionService" then
					return {
						HasTag = function()
							return false
						end,
					}
				end
				if name == "EncodingService" then
					return {}
				end
				return { Shared = { Mesh = { BakedMesh = {}, PackedMesh = {} } } }
			end,
		},
		require = function(module)
			return module
		end,
	}, {
		__index = function(_, key)
			return r[key] or globals[key]
		end,
	})
)
local presentation = presentationSource()
local board = r.Instance.new("Model")
local arch = r.Instance.new("Part")
arch.Anchored = true
arch.Size = r.Vector3.new(24, 5, 2)
arch.CFrame = r.CFrame.new(6, 8, -3) * r.CFrame.Angles(0, 0.45, 0)
arch.Transparency = 1
arch.Parent = board
local reference = r.Instance.new("MeshPart")
local visual = presentation.attach(arch, "propkit/board_arch", reference)
local weld = visual:FindFirstChildOfClass("WeldConstraint")
assert(visual.Parent == arch and visual.CFrame == arch.CFrame and visual.Size == arch.Size)
assert(visual.Massless and not visual.Anchored and not visual.CanQuery and not visual.CanCollide)
assert(
	weld and weld.Part0 == arch and weld.Part1 == visual,
	"The hydrated crest cannot follow its board anchor"
)

print(
	"Mesh streaming: same-floor selection, hysteresis, nearest phone budget, isolated fallback and template disposal passed"
)
