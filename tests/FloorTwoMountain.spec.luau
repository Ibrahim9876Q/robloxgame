--!strict

local Modules = require("./SharedModules")
local fixture = require("./tools/WorldFixture")
local roblox = require("@lune/roblox")
local modules = fixture.worldModules
local mountain = fixture.load(modules.FloorTwoLayout)
local layout = fixture.load(modules.Layout)
local world = fixture.load(fixture.systems.WorldBuilder).buildGeometry()
local terrain = assert(world.Geometry:FindFirstChild("Floor2"))
local route = assert(terrain:FindFirstChild("Mountain Trail"))
local zones = {}
local floorOrder = {}
for _, def in Modules.Config.Zones do
	zones[def.id] = def
	if def.floor == mountain.floor then
		table.insert(floorOrder, def.id)
	end
end

local arrival = roblox.Vector3.new(76, mountain.base, -62)
local field = world.Fields.twilight_field
local spawn = world.Spawns.twilight_field
local prime = world.RuneAltars.prime
assert(floorOrder[1] == "twilight_field", "Twilight must head the floor directory")
assert(
	(field.Position - arrival).Magnitude < 96 and (spawn.Position - arrival).Magnitude < 24,
	"Lift arrival must lead to the field"
)
assert(
	field.Position.Y > mountain.base - 1 and field.Position.Y < mountain.base,
	"Field must sit at plaza elevation"
)
assert((prime.Position - field.Position).Magnitude < 84, "Prime must be in the arrival plaza")
assert(
	prime:GetAttribute("Floor") == 2
		and world.Boards.TwilightEssenceUpgrades:GetAttribute("Floor") == 2,
	"Plaza boards and altars must hydrate on Floor 2"
)
for _, definition in Modules.Config.RuneAltars do
	if definition.id == "prime" then
		assert(
			definition.zone == "twilight_field" and definition.requirement.amount == 5,
			"Prime should keep its original milestone at the new location"
		)
	end
end
local twilight = zones.twilight_field.requirement
assert(
	twilight.kind == "ascensions" and twilight.amount == zones.starfall_isle.requirement.amount,
	"Twilight must open with Floor 2 progression"
)
for _, definition in Modules.Config.Fields do
	if definition.id == "twilight_field" then
		assert(definition.valueMult == 25, "Twilight must yield x25 Essence")
	end
end

local previousEnd = mountain.entry
local previousMilestone = twilight.amount
assert(#route:GetChildren() == #mountain.terraces, "Every terrace must have one path segment")
for index, terrace in mountain.terraces do
	local district = layout.district(terrace.id)
	assert(floorOrder[index + 1] == terrace.id, "Directory order diverges from ascent")
	local segment = assert(route:FindFirstChild(terrace.title))
	assert(
		segment:GetAttribute("MountainDestination") == terrace.id,
		"Trail uses the wrong destination"
	)
	assert(segment:GetAttribute("MountainSegment") == index, "Trail segments are out of order")
	local inlay = assert(segment:FindFirstChild("Blender Trail Inlay"), terrace.id)
	assert(
		inlay:GetAttribute("BakedMesh") == "paths12/mountain_" .. terrace.id,
		"Missing trail trim bake"
	)
	assert(
		inlay:GetAttribute("MountainDestination") == terrace.id,
		"Trim must use its own milestone"
	)
	local marker = assert(segment:FindFirstChild("Trail Marker"), terrace.id)
	assert(
		marker:GetAttribute("BakedMesh") == "props12/phase14_segment_marker",
		"Missing trail sign bake"
	)

	local requirement = zones[terrace.id].requirement
	assert(
		requirement.kind == "ascensions" and requirement.amount >= previousMilestone,
		"Milestones must follow the climb"
	)
	previousMilestone = requirement.amount

	local previous = mountain.point(index, 0)
	local start = previous
	assert((start - previousEnd).Magnitude < 0.01, "Mountain segments must meet")
	for step = 1, 128 do
		local point = mountain.point(index, step / 128)
		local delta = point - previous
		local run = roblox.Vector2.new(delta.X, delta.Z).Magnitude
		assert(run > 0 and delta.Y >= -0.0001 and delta.Y / run < 0.22, "Trail grade")
		assert(not layout.hole(2, point, mountain.width / 2), "Trail crosses a lift")
		previous = point
	end
	previousEnd = previous
	assert(
		math.abs(district.center.Y - previousEnd.Y) < 0.005 and previousEnd.Y > start.Y,
		"Incline must meet its terrace at a higher elevation"
	)
	assert(
		world.Spawns[terrace.id]:GetAttribute("Floor") == 2 and world.Gates[terrace.id].Sign,
		"Terrace needs an arrival and milestone sign"
	)

	local colliders = 0
	for _, part in segment:GetChildren() do
		if part.Name == "Mountain Incline" then
			assert(
				part.Transparency == 1 and part.CanCollide,
				"Incline collision must stay invisible"
			)
			assert(
				part.CFrame.UpVector.Y > 0.975 and part.Size.X == mountain.width,
				"Incline width or grade changed"
			)
			colliders += 1
		end
	end
	assert(colliders > 4, "Missing ramp geometry")
	local spur = assert(segment:FindFirstChild("Terrace Spur"), terrace.id)
	assert(spur.CanCollide and spur:GetAttribute("MapWalkway") == true, "Missing terrace spur")
end
assert(previousEnd.Y - mountain.base == 80, "The final terrace must reach the summit")
print("Floor 2 mountain: arrival, milestones, gentle continuous route and summit passed")
