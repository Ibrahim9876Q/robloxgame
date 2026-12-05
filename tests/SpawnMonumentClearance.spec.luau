--!strict
local r = require("@lune/roblox")
local fixture = require("./tools/WorldFixture")
local modules = fixture.worldModules
local load = fixture.load

local builder = load(fixture.systems.WorldBuilder)
builder.init()
builder.start()

local world = assert(fixture.services.Workspace.World)
local bounds = load(modules.MapBounds)
local layout = load(modules.Layout)
local monument = load(modules.MonumentClearance)
local scenery = load(modules.CosmosScenery)
local reservation = assert(monument.reservation(world))
local footprint = bounds.footprint(reservation)
local blossomGate = {
	kind = "prop",
	style = "gate",
	cframe = r.CFrame.new(-22, 6.9, 117),
	size = r.Vector3.new(20, 12, 4),
}

assert(
	bounds.overlaps(
		footprint,
		bounds.footprint({ frame = blossomGate.cframe, size = blossomGate.size })
	),
	"The reservation must cover the reported Blossom Gate collision"
)
assert(
	not scenery.clear(scenery.reservations(world), 1, blossomGate),
	"The old Blossom Gate slot must be rejected"
)
-- The forced Terrain fixture omits the Decor module and still builds its scenery slots.
if not fixture.fallback then
	local obstacles = load(modules.Decor.Obstacles)
	local placement = load(modules.Decor.Placement)
	local index = obstacles.collect(world)
	assert(
		placement.blocked(index, { frame = blossomGate.cframe, size = blossomGate.size }),
		"Fallback decor placement must also reject the old gate"
	)
end

local checked = 0
for _, island in layout.islands() do
	if island.floor == 1 then
		for _, slot in layout.decorSlots(island.id) do
			local area = bounds.footprint({ frame = slot.cframe, size = slot.size })
			assert(
				not bounds.overlaps(footprint, area),
				`{island.id} decor slot at {slot.cframe.Position} overlaps the monument`
			)
			checked += 1
		end
	end
end
assert(checked > 0, "Expected populated Floor 1 decor slots")
print(`Monument clearance: rejected Blossom Gate and checked {checked} Floor 1 decor slots`)
