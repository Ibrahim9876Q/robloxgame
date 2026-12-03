--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local REQUEST_INTERVAL = 2
local ARRIVAL_OFFSET = Vector3.new(0, 3, 0)
local requestedAt: { [Player]: number } = {}
local zones: { [string]: boolean } = {}
for _, zone in Config.Zones do
	zones[zone.id] = true
end

local TeleportService = {}

function TeleportService.teleport(player: Player, zoneId: string): boolean
	if not zones[zoneId] then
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
