--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local FloorAccess = require(Shared.FloorAccess)
local Net = require(Shared.Net)
local FloorLift = require(script.Parent.FloorLift)
local MoonService = require(script.Parent.MoonService)
local StateService = require(script.Parent.StateService)

local REQUEST_INTERVAL = 2
local ARRIVAL_OFFSET = Vector3.new(0, 3, 0)
local requestedAt: { [Player]: number } = {}
local TeleportService = {}

function TeleportService.teleport(player: Player, zoneId: string): boolean
	local zone = FloorAccess.zone(zoneId)
	if not zone then
		return false
	end
	local data = StateService.get(player)
	local locked = if data then FloorAccess.lockedFloor(data.zones, zone.floor) else nil
	local denial = if not data
		then "Your progress is still loading."
		elseif locked then `Floor {zone.floor} is locked. {locked.requirement.label}.`
		elseif not data.zones[zone.id] then `{zone.name} is locked. {zone.requirement.label}.`
		elseif FloorLift.isRiding(player) then "Wait for the lift to arrive."
		else nil
	if denial then
		Net.event("Notify"):FireClient(player, { text = denial, kind = "info" })
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local world = workspace:FindFirstChild("World")
	local spawns = world and world:FindFirstChild("Spawns")
	local spawn = spawns and spawns:FindFirstChild(zoneId)
	if
		not character
		or not character:IsDescendantOf(workspace)
		or not humanoid
		or humanoid.Health <= 0
		or not root
		or not root:IsA("BasePart")
		or not spawn
		or not spawn:IsA("BasePart")
	then
		return false
	end

	character:PivotTo(spawn.CFrame + ARRIVAL_OFFSET)
	MoonService.dropCargo(player)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	return true
end

local function request(player: Player, zoneId: unknown, ...: unknown)
	local now = os.clock()
	if player.Parent ~= Players or now - (requestedAt[player] or -math.huge) < REQUEST_INTERVAL then
		return
	end
	requestedAt[player] = now
	if type(zoneId) == "string" and select("#", ...) == 0 then
		TeleportService.teleport(player, zoneId)
	end
end

function TeleportService.init()
	local requesting = Net.event("Teleport").OnServerEvent:Connect(request)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		requestedAt[player] = nil
	end)
	game:BindToClose(function()
		requesting:Disconnect()
		leaving:Disconnect()
	end)
end

function TeleportService.start() end

return TeleportService
