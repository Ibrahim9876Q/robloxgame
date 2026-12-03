--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Effects = require(Shared.Effects)
local Net = require(Shared.Net)

local FADE = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local REDUCED_FADE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local GateController = {}

function GateController.init() end

function GateController.start()
	local stateController = require(script.Parent.StateController)
	local gates = Workspace:WaitForChild("World"):WaitForChild("Gates")
	local colors: { [string]: Color3 } = {}
	for _, zone in Config.Zones do
		colors[zone.id] = zone.accent
	end
	local barriers: { [string]: BasePart } = {}
	local unlocked: { [string]: boolean } = {}
	local tweens: { [BasePart]: Tween } = {}
	local receivedState = false

	local function unlock(zoneId: string, animate: boolean)
		local color = colors[zoneId]
		if not color or unlocked[zoneId] then
			return
		end
		unlocked[zoneId] = true
		local barrier = barriers[zoneId]
		if not barrier then
			return
		end
		barrier.CanCollide = false
		if animate then
			local state = stateController.get()
			local info = if state and state.data.settings.reducedEffects then REDUCED_FADE else FADE
			local tween = TweenService:Create(barrier, info, { LocalTransparencyModifier = 1 })
			tweens[barrier] = tween
			tween:Play()
			Effects.Burst.unlock(barrier.Position, color)
		else
			barrier.LocalTransparencyModifier = 1
		end
	end

	local function track(instance: Instance)
		if instance.Name ~= "Barrier" or not instance:IsA("BasePart") then
			return
		end
		local model = instance.Parent
		if
			not model
			or not model:IsA("Model")
			or model.Parent ~= gates
			or not colors[model.Name]
		then
			return
		end
		local zoneId = model.Name
		barriers[zoneId] = instance
		if unlocked[zoneId] then
			instance.CanCollide = false
			instance.LocalTransparencyModifier = 1
		end
	end

	local added = gates.DescendantAdded:Connect(track)
	local removing = gates.DescendantRemoving:Connect(function(instance: Instance)
		if instance.Name ~= "Barrier" or not instance:IsA("BasePart") then
			return
		end
		local parent = instance.Parent
		if parent and barriers[parent.Name] == instance then
			barriers[parent.Name] = nil
		end
		local tween = tweens[instance]
		if tween then
			tween:Destroy()
			tweens[instance] = nil
		end
	end)
	for _, model in gates:GetChildren() do
		local barrier = model:FindFirstChild("Barrier")
		if barrier then
			track(barrier)
		end
	end

	local function applySnapshot()
		local state = stateController.get()
		if not state then
			return
		end
		for zoneId, open in state.data.zones do
			if open then
				unlock(zoneId, receivedState)
			end
		end
		receivedState = true
	end
	local changed = stateController.changed:Connect(applySnapshot)
	local event = Net.event("ZoneUnlocked").OnClientEvent:Connect(function(zoneId: string)
		unlock(zoneId, true)
	end)
	applySnapshot()

	script.Destroying:Once(function()
		added:Disconnect()
		removing:Disconnect()
		changed:Disconnect()
		event:Disconnect()
		for _, tween in tweens do
			tween:Destroy()
		end
		table.clear(tweens)
		table.clear(barriers)
	end)
end

return GateController
