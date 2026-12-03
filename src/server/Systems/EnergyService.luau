--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)

local SAMPLE_INTERVAL = 0.25
local MAX_PAD_HEIGHT = 10

local EnergyService = {}

function EnergyService.getRoot(character: Model): BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

function EnergyService.isInsideRegion(position: Vector3, region: BasePart): boolean
	local point = region.CFrame:PointToObjectSpace(position)
	local half = region.Size * 0.5
	return math.abs(point.X) <= half.X
		and math.abs(point.Y) <= half.Y
		and math.abs(point.Z) <= half.Z
end

function EnergyService.isStandingOnPad(character: Model, pad: BasePart): boolean
	local root = EnergyService.getRoot(character)
	if not root then
		return false
	end
	local frame = pad.CFrame
	local point = frame:PointToObjectSpace(root.Position)
	local half = pad.Size * 0.5
	-- Roblox cylinders run along local X, including when rotated to lie flat.
	if pad:IsA("Part") and pad.Shape == Enum.PartType.Cylinder then
		local height = point.X * math.sign(frame.RightVector.Y) - half.X
		return height >= 0
			and height <= MAX_PAD_HEIGHT
			and (point.Y / half.Y) ^ 2 + (point.Z / half.Z) ^ 2 <= 1
	end
	local height = point.Y * math.sign(frame.UpVector.Y) - half.Y
	return height >= 0
		and height <= MAX_PAD_HEIGHT
		and math.abs(point.X) <= half.X
		and math.abs(point.Z) <= half.Z
end

function EnergyService.init() end

function EnergyService.start()
	local state = require(script.Parent.StateService)
	local requirements = require(script.Parent.ActivityRequirements)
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
			if data and stats and character and EnergyService.isStandingOnPad(character, pad) then
				if not data.zones.storm_spire then
					occupants[player] = nil
					requirements.notify(player, "storm_spire")
					continue
				end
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
