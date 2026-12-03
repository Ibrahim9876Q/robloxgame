--!strict
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local Workspace = game:GetService("Workspace")

local WorldContext = {}

function WorldContext.folder(name: string): Instance?
	local world = Workspace:FindFirstChild("World")
	return if world then world:FindFirstChild(name) else nil
end

function WorldContext.part(folder: string, name: string): BasePart?
	local parent = WorldContext.folder(folder)
	local child = if parent then parent:FindFirstChild(name) else nil
	return if child and child:IsA("BasePart") then child else nil
end

local function contains(region: BasePart, position: Vector3): boolean
	local p = region.CFrame:PointToObjectSpace(position)
	local half = region.Size * 0.5
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

function WorldContext.inZone(position: Vector3, zone: Types.ZoneId): boolean
	local region = WorldContext.part("Zones", zone)
	return region ~= nil and contains(region, position)
end

function WorldContext.position(player: Player): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return if root
			and root:IsA("BasePart")
			and humanoid
			and humanoid.Health > 0
		then root.Position
		else nil
end

function WorldContext.zoneAt(position: Vector3): Types.ZoneDef?
	local zones = WorldContext.folder("Zones")
	if not zones then
		return nil
	end
	local nearest: Types.ZoneDef? = nil
	local smallest = math.huge
	for _, zone in Config.Zones do
		local region = zones:FindFirstChild(zone.id)
		if region and region:IsA("BasePart") then
			local area = region.Size.X * region.Size.Z
			if area < smallest and contains(region, position) then
				nearest, smallest = zone, area
			end
		end
	end
	return nearest
end

return WorldContext
