--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)

local SAMPLE_INTERVAL = 0.25
local PAD_VERTICAL_TOLERANCE = 1.25

local EnergyService = {}

function EnergyService.isStandingOnPad(character: Model, pad: BasePart): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return false
	end
	local footOffset = root.Size.Y * 0.5 + humanoid.HipHeight
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		local leg = character:FindFirstChild("Left Leg")
		if leg and leg:IsA("BasePart") then
			footOffset += leg.Size.Y
		end
	end
	local point = pad.CFrame:PointToObjectSpace(root.Position - Vector3.new(0, footOffset, 0))
	local half = pad.Size * 0.5
	-- Roblox cylinders run along local X, including when rotated to lie flat.
	if pad:IsA("Part") and pad.Shape == Enum.PartType.Cylinder then
		return math.abs(point.X) <= half.X + PAD_VERTICAL_TOLERANCE
			and (point.Y / half.Y) ^ 2 + (point.Z / half.Z) ^ 2 <= 1
	end
	return math.abs(point.Y) <= half.Y + PAD_VERTICAL_TOLERANCE
		and math.abs(point.X) <= half.X
		and math.abs(point.Z) <= half.Z
end

function EnergyService.init() end

function EnergyService.start()
	local state = require(script.Parent.StateService)
	local pad = Workspace:WaitForChild("World"):WaitForChild("Pads"):WaitForChild("EnergyPad")
	assert(pad:IsA("BasePart"), "World.Pads.EnergyPad must be a BasePart")
	local occupants: { [Player]: Model } = {}
	local leaving = Players.PlayerRemoving:Connect(function(player)
		occupants[player] = nil
	end)
	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < SAMPLE_INTERVAL then
			return
		end
		local duration = elapsed
		elapsed = 0
		for _, player in Players:GetPlayers() do
			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			if
				data
				and data.zones.storm_spire
				and stats
				and character
				and EnergyService.isStandingOnPad(character, pad)
			then
				if occupants[player] == character then
					state.addCurrency(
						player,
						"energy",
						BigNum.mulNum(stats.energyPerSecond, duration)
					)
				end
				occupants[player] = character
			else
				occupants[player] = nil
			end
		end
	end)
	script.Destroying:Once(function()
		leaving:Disconnect()
		heartbeat:Disconnect()
		table.clear(occupants)
	end)
end

return EnergyService
