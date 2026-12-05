--!strict
local Zones = require(script.Parent.Config.Zones)
local Types = require(script.Parent.Types)

local FloorAccess = {}
local entries: { Types.ZoneId } = { "pale_hollow", "twilight_field", "astral_field" }
local zones: { [string]: Types.ZoneDef } = {}
for _, zone in Zones do
	zones[zone.id] = zone
end

function FloorAccess.entry(floor: number): Types.ZoneDef?
	local id = entries[floor]
	return if id then zones[id] else nil
end

-- Zone unlocks are saved milestones. Navigation respects them across progression resets.
function FloorAccess.lockedFloor(unlocked: { [string]: boolean }, floor: number): Types.ZoneDef?
	local entry = FloorAccess.entry(floor)
	return if entry and not unlocked[entry.id] then entry else nil
end

function FloorAccess.zone(id: string): Types.ZoneDef?
	return zones[id]
end

return FloorAccess
