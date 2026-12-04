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
	local warnings = {}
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
	local placementAudit = {
		originIssue = function(part)
			return if part.Position.X == 0 then "anchor is within 2 studs of the origin" else nil
		end,
		boundsIssue = function()
			return nil
		end,
		visualIssue = function()
			return nil
		end,
	}
	local placement = { tag = "BakedMeshVisual", fallbackTag = "BakedMeshFallback" }
	local motion = {
		floor = function(y)
			return math.floor(y / 220 + 0.5) + 1
		end,
	}
	setfenv(
		source,
		setmetatable({
			warn = function(message)
				table.insert(warnings, message)
			end,
			script = { Parent = { Presentation = presentation, PlacementAudit = placementAudit } },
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

	local update, stop, snapshot = source().watch(world, mobile)
	return {
		active = active,
		loaded = loaded,
		destroyed = destroyed,
		warnings = warnings,
		update = update,
		snapshot = snapshot,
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
		place = function(
			key: string,
			x: number,
			floor: number,
			proxy: boolean?,
			group: string?,
			floorWide: boolean?,
			visibleTransparency: number?
		)
			local part = {
				Parent = world,
				Position = r.Vector3.new(x, (floor - 1) * 220, 0),
				Transparency = 1,
				LocalTransparencyModifier = 0,
				IsA = function(_, className)
					return className == "BasePart"
				end,
				IsDescendantOf = function(_, parent)
					return parent == world
				end,
				GetFullName = function()
					return "World.TestAnchor"
				end,
				GetAttribute = function(_, attribute)
					return if attribute == "BakedMesh"
						then key
						elseif attribute == "Floor" then floor
						elseif attribute == "BakedFallbackGroup" then group
						elseif attribute == "BakedFloorWide" then floorWide
						elseif
							attribute == "BakedFallbackVisibleTransparency"
						then visibleTransparency
						else nil
				end,
			}
			local tag = if proxy
				then (if group then placement.fallbackTag else "BakedMapFallback")
				else placement.tag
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
assert(proxy1.Transparency == 1 and proxy2.Transparency == 1)
assert(desktop.active[tree] == nil and desktop.active[outside] == nil)
assert(desktop.snapshot().pending == 4, "Queued anchors should remain invisible")
desktop.flush()
desktop.update(r.Vector3.zero)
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
for i = 1, 58 do
	near[i] = phone.place("propkit/item" .. i, i * 3, 1)
end
phone.update(r.Vector3.zero)
phone.flush()
assert(#phone.loaded == 56 and phone.active[phoneFar] == nil)
assert(phone.active[near[1]] == "mesh" and phone.active[near[58]] == nil)
assert(phone.snapshot().hydrated == 56 and phone.snapshot().eligible == 58)
phone.update(r.Vector3.new(0, 440, 0))
assert(next(phone.active) == nil and phone.destroyed["propkit/item1"] == 1)
phone.stop()

for _, settings in { { mobile = false, limit = 760 }, { mobile = true, limit = 420 } } do
	local crowded = harness(settings.mobile)
	local pathAnchor = crowded.place("paths12/floor1", 900, 1, false, nil, true)
	for i = 1, settings.limit do
		crowded.place("trees/shared", 1 + i % 190, 1)
	end
	crowded.update(r.Vector3.zero)
	assert(
		next(crowded.active) == nil,
		"Instance cap admission showed a substitute before hydration"
	)
	crowded.flush()
	assert(crowded.active[pathAnchor] == "mesh", "Infrastructure lost its slot in a crowded floor")
	local counts = crowded.snapshot()
	assert(counts.eligible == settings.limit + 1 and counts.hydrated == settings.limit)
	crowded.stop()
end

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

local paths = harness(false)
local path = paths.place("paths12/floor1", 900, 1, false, "floor1 paths", true)
local authored = paths.place("", 400, 1, true, "floor1 paths")
local hiddenCollider = paths.place("", 400, 1, true, "floor1 paths", false, 0)
local incomplete = paths.place("", 400, 1, true, "floor1 partial group")
local incompleteCollider = paths.place("", 400, 1, true, "floor1 partial group", false, 0)
paths.place("paths12/segment1", 900, 1, false, "floor1 partial group", true)
paths.place("paths12/blocked", 900, 1, false, "floor1 partial group", true)
paths.update(r.Vector3.zero)
assert(authored.LocalTransparencyModifier == 1 and incomplete.LocalTransparencyModifier == 1)
assert(
	hiddenCollider.Transparency == 1 and incompleteCollider.Transparency == 1,
	"Pending mesh showed a fallback collider"
)
paths.flush()
assert(paths.active[path] == "mesh" and authored.LocalTransparencyModifier == 1)
assert(hiddenCollider.Transparency == 1 and hiddenCollider.LocalTransparencyModifier == 0)
assert(
	incomplete.LocalTransparencyModifier == 0 and incompleteCollider.Transparency == 0,
	"A confirmed mesh failure did not reveal its fallback"
)
paths.update(r.Vector3.new(0, 220, 0))
assert(
	authored.LocalTransparencyModifier == 1 and incomplete.LocalTransparencyModifier == 1,
	"An evicted path revealed authored fallback"
)
assert(hiddenCollider.Transparency == 1 and incompleteCollider.Transparency == 1)
paths.stop()
assert(
	authored.LocalTransparencyModifier == 0 and hiddenCollider.Transparency == 1,
	"Stopping hydration did not restore original transparency"
)

local a = harness(false)
a.place("propkit/board_crest", 0, 1)
a.update(r.Vector3.zero)
a.flush()
a.update(r.Vector3.zero)
assert(#a.warnings == 1 and a.warnings[1]:find("World.TestAnchor", 1, true))
a.stop()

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
local weld = visual:FindFirstChildOfClass("Weld")
assert(visual.Parent == arch and visual.CFrame == arch.CFrame and visual.Size == arch.Size)
assert(visual.Massless and not visual.Anchored and not visual.CanQuery and not visual.CanCollide)
assert(
	weld and weld.Part0 == arch and weld.Part1 == visual and weld.C0 == r.CFrame.identity,
	"The hydrated crest cannot follow its board anchor"
)

for _, shape in { "RingY", "RingZ" } do
	arch:SetAttribute("BakedFallbackShape", shape)
	local proxy = assert(presentation.attach(arch, "props12/portal", nil))
	assert(proxy.Transparency == 1, "Open-ring fallback filled its opening")
	local segments = 0
	for _, segment in proxy:GetChildren() do
		if segment:IsA("BasePart") then
			segments += 1
			local joint = segment:FindFirstChildOfClass("Weld")
			assert(joint and joint.Part0 == arch and joint.Part1 == segment)
			local relative = arch.CFrame:PointToObjectSpace(segment.CFrame.Position)
			assert(math.abs(if shape == "RingY" then relative.Y else relative.Z) < 0.001)
			assert(not segment.CanCollide and not segment.CanTouch)
		end
	end
	assert(segments == 8)
	proxy:Destroy()
end
arch:SetAttribute("BakedFallbackShape", "None")
assert(presentation.attach(arch, "paths12/deck", nil) == nil)
assert(presentation.attach(arch, "paths12/deck", reference), "Fallback option hid a valid mesh")
arch:SetAttribute("BakedFallbackShape", "CylinderY")
local cylinder = assert(presentation.attach(arch, "props12/platform", nil))
assert(cylinder.Shape == r.Enum.PartType.Cylinder and cylinder.Size.X == arch.Size.Y)
assert((cylinder.CFrame.RightVector - arch.CFrame.UpVector).Magnitude < 0.001)

print(
	"Mesh streaming: same-floor selection, hysteresis, nearest phone budget, isolated fallback and template disposal passed"
)
