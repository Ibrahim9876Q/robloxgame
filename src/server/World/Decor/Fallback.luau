--!strict

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Fallback = {}
export type Island = {
	id: string,
	floor: number,
	center: Vector3,
	radius: number,
	theme: string,
	accent: Color3,
	accent2: Color3,
}
export type SlotKind = "tree" | "prop" | "lantern" | "cluster"
export type Slot = { cframe: CFrame, size: Vector3, kind: SlotKind, style: string? }
export type LayoutApi = {
	islands: () -> { Island },
	heightAt: (Vector3) -> number?,
	decorSlots: (string) -> { Slot },
	boardSlots: () -> { [string]: CFrame },
}

local V = Vector3.new
local kinds: { SlotKind } = { "tree", "prop", "lantern", "prop", "tree", "cluster", "prop", "prop" }

function Fallback.layout(world: Instance): LayoutApi
	local zones = world:FindFirstChild("Zones")
	local markers = world:FindFirstChild("Islands")
	local spawns = world:FindFirstChild("Spawns")
	local islands: { Island } = {}
	local slots: { [string]: { Slot } } = {}
	for _, zone in Config.Zones do
		local region = zones and zones:FindFirstChild(zone.id)
		local marker = markers and markers:FindFirstChild(zone.id)
		local center = marker and marker:GetAttribute("Center")
		local radius = marker and marker:GetAttribute("Radius")
		local spawn = spawns and spawns:FindFirstChild(zone.id)
		if typeof(center) ~= "Vector3" and region and region:IsA("BasePart") then
			local y = if spawn and spawn:IsA("BasePart")
				then spawn.Position.Y
				else region.Position.Y - 27
			center = V(region.Position.X, y, region.Position.Z)
			radius = math.min(region.Size.X, region.Size.Z) / 2
		end
		if typeof(center) ~= "Vector3" or typeof(radius) ~= "number" or radius < 15 then
			continue
		end
		local island: Island = {
			id = zone.id,
			floor = zone.floor,
			center = center,
			radius = radius,
			theme = zone.id,
			accent = zone.accent,
			accent2 = zone.accent,
		}
		table.insert(islands, island)
		local ringSlots: { Slot } = {}
		slots[zone.id] = ringSlots
		for ring = 1, 2 do
			local distance = radius * (if ring == 1 then 0.8 else 0.57)
			local count = math.max(8, math.floor(distance * math.pi * 2 / 18))
			for index = 0, count - 1 do
				local angle = (index + ring * 0.41) * math.pi * 2 / count
				local point = center + V(math.cos(angle), 0, math.sin(angle)) * distance
				local kind: SlotKind = kinds[(index + ring * 3) % #kinds + 1]
				local slot: Slot = {
					cframe = CFrame.lookAt(point, center),
					size = if kind == "tree" then V(14, 18, 14) else V(9, 13, 9),
					kind = kind,
				}
				table.insert(ringSlots, slot)
			end
		end
	end

	local function heightAt(point: Vector3): number?
		local result: number? = nil
		local best = math.huge
		for _, island in islands do
			local offset = point - island.center
			local heightGap = math.abs(offset.Y)
			if
				heightGap < math.min(60, best)
				and Vector2.new(offset.X, offset.Z).Magnitude <= island.radius
			then
				best, result = heightGap, island.center.Y
			end
		end
		return result
	end
	return {
		islands = function()
			return islands
		end,
		heightAt = heightAt,
		decorSlots = function(id)
			return slots[id] or {}
		end,
		boardSlots = function()
			return {}
		end,
	}
end

return Fallback
