--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Modules = require("./SharedModules")
local fixture = require("./tools/WorldFixture")
local Space = Modules.Config.Space

local chain = luau.load(fs.readFile("src/shared/StarChain.luau"), {
	environment = {
		script = { Parent = { Config = { Space = Space } } },
		require = function(module: unknown)
			return module
		end,
	},
})()

local step, advanced, multiplier = chain.advance(0, 0, 0)
assert(step == 1 and advanced and multiplier == 1, "First pickup must start a chain")
step, advanced, multiplier = chain.advance(step, 1, Space.STAR_CHAIN_STEP_DISTANCE - 0.01)
assert(step == 1 and not advanced and multiplier == 1, "Stationary pickups must not chain")
for expected = 2, Space.STAR_CHAIN_MAX do
	step, advanced, multiplier =
		chain.advance(step, Space.STAR_CHAIN_WINDOW, Space.STAR_CHAIN_STEP_DISTANCE)
	assert(step == expected and advanced)
	assert(
		multiplier
			== 1
				+ math.max(0, expected - Space.STAR_CHAIN_BONUS_AT + 1) * Space.STAR_CHAIN_STEP_BONUS
	)
end
local capped, continues, maxMultiplier = chain.advance(step, 1, Space.STAR_CHAIN_STEP_DISTANCE)
assert(
	capped == step and continues and maxMultiplier == multiplier,
	"Chain cap must not break the chain"
)
local restarted, renewed, base = chain.advance(step, Space.STAR_CHAIN_WINDOW + 0.01, 100)
assert(restarted == 1 and renewed and base == 1, "Expired chains must restart at base yield")

local world = fixture.load(fixture.systems.WorldBuilder).buildGeometry()
local plaza = world.Geometry.Floor2
local portals = 0
for _, part in plaza:GetDescendants() do
	if part:GetAttribute("MapPortal") then
		assert(part:GetAttribute("MapPortal") == "LobbyPortal")
		portals += 1
	end
end
assert(
	portals == 1 and world.Trees.LobbyPortal.PortalEntrance,
	"Exactly one Floor 2 lobby portal must be usable"
)
for _, id in { "galaxy", "lunar", "comet" } do
	assert(world.Trees[id] and not world.Trees[id]:FindFirstChild("PortalEntrance"))
end
assert(world.Trees.solar.PortalEntrance, "Floor 3 keeps its district portals")
local arrivalCourt = plaza["Arrival Court"]
local platform = arrivalCourt["Directory Forecourt"]
local foundation = arrivalCourt["Arrival Plaza Foundation"]
local offset = platform.Position - foundation.Position
assert(
	math.abs(offset.X) < 0.01 and math.abs(offset.Z) < 0.01,
	"Directory platform must be centered"
)
assert(world.Moon.Refinery and world.Moon.Node1 and world.Pads.GalaxyFeed and world.Comets.Landing1)

local grids: { [string]: { string } } = {}
for _, node in Modules.Config.Trees do
	local grid = grids[node.tree] or {}
	local slot = tostring(node.grid)
	assert(not table.find(grid, slot), "Tree tiles share a slot")
	table.insert(grid, slot)
	grids[node.tree] = grid
end
assert(table.concat(grids.lunar) ~= table.concat(grids.comet))
print("Phase 15 activities: Star Chain, tree layouts, lobby portal and station anchors passed")
