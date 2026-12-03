--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Effects = require(Shared.Effects)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

type AnimatedPart = { part: BasePart, offset: CFrame }
type Visual = {
	model: Model,
	parts: { AnimatedPart },
	baseScale: number,
	scale: number,
	born: number,
	phase: number,
	lowDetail: boolean,
}
type Drop = {
	spawn: Types.EssenceSpawn,
	visual: Visual?,
	flight: Model?,
	retryAt: number,
}

local BATCH_INTERVAL = 0.1
local PICKUP_RETRY = 1
local MAX_COLLECT_IDS = 200
local QUEUED = math.huge
local DETAIL_RANGE = 70
local POP_TIME = 0.28
local INITIAL_SCALE = 0.45
local HOVER_HEIGHT = 0.75
local BOB_HEIGHT = 0.19

local EssenceController = {}

local function getRoot(): BasePart?
	local character = Players.LocalPlayer.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function useLowDetail(position: Vector3, reduced: boolean): boolean
	local camera = Workspace.CurrentCamera
	return reduced
		or (camera ~= nil and (camera.CFrame.Position - position).Magnitude > DETAIL_RANGE)
end

local function refreshParts(visual: Visual)
	table.clear(visual.parts)
	local pivot = visual.model:GetPivot()
	for _, descendant in visual.model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local relative = pivot:ToObjectSpace(descendant.CFrame)
			local offset = CFrame.new(relative.Position / visual.scale) * relative.Rotation
			table.insert(visual.parts, { part = descendant, offset = offset })
		end
	end
end

local function createVisual(
	spawn: Types.EssenceSpawn,
	folder: Folder,
	now: number,
	reduced: boolean
): Visual
	local model = Effects.Essence.create(spawn.tier)
	local lowDetail = useLowDetail(spawn.position, reduced)
	Effects.Essence.setDetail(model, if lowDetail then "low" else "high")
	local visual: Visual = {
		model = model,
		parts = {},
		baseScale = model:GetScale(),
		scale = 1,
		born = now,
		phase = (spawn.id * 2.39996) % (2 * math.pi),
		lowDetail = lowDetail,
	}
	refreshParts(visual)
	visual.scale = if reduced then 1 else INITIAL_SCALE
	model:ScaleTo(visual.baseScale * visual.scale)
	model:PivotTo(CFrame.new(spawn.position + Vector3.new(0, HOVER_HEIGHT * visual.scale, 0)))
	model.Parent = folder
	return visual
end

local function moveVisual(
	drop: Drop,
	visual: Visual,
	now: number,
	reduced: boolean,
	parts: { BasePart },
	poses: { CFrame }
)
	if visual.scale ~= 1 then
		local progress = math.min((now - visual.born) / POP_TIME, 1)
		local eased =
			TweenService:GetValue(progress, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		visual.scale = if reduced then 1 else INITIAL_SCALE + (1 - INITIAL_SCALE) * eased
		visual.model:ScaleTo(visual.baseScale * visual.scale)
	end
	local phase = now * 2.6 + visual.phase
	local bob = math.sin(phase) * (if reduced then BOB_HEIGHT * 0.4 else BOB_HEIGHT)
	local offset = Vector3.new(0, (HOVER_HEIGHT + bob) * visual.scale, 0)
	local pose = CFrame.new(drop.spawn.position + offset) * CFrame.Angles(0, now + visual.phase, 0)
	for _, animated in visual.parts do
		local localPose = animated.offset
		if visual.scale ~= 1 then
			localPose = CFrame.new(localPose.Position * visual.scale) * localPose.Rotation
		end
		table.insert(parts, animated.part)
		table.insert(poses, pose * localPose)
	end
end

function EssenceController.init() end

function EssenceController.start()
	local stateController = require(script.Parent.StateController)
	local collectRemote = Net.event("CollectEssence")
	local folder = Instance.new("Folder")
	folder.Name = "LocalEssences"
	folder.Parent = Workspace

	local drops: { [number]: Drop } = {}
	local moveParts: { BasePart } = {}
	local movePoses: { CFrame } = {}
	local pickupIds: { number } = table.create(MAX_COLLECT_IDS)
	local state = stateController.get()
	local reduced = state ~= nil and state.data.settings.reducedEffects
	local changed = stateController.changed:Connect(function(value)
		state = value
		reduced = value.data.settings.reducedEffects
	end)
	local spawned = Net.event("EssenceSpawned").OnClientEvent
		:Connect(function(batch: { Types.EssenceSpawn })
			local now = os.clock()
			for _, spawn in batch do
				if not drops[spawn.id] then
					drops[spawn.id] = {
						spawn = spawn,
						visual = createVisual(spawn, folder, now, reduced),
						flight = nil,
						retryAt = 0,
					}
				end
			end
		end)
	local removed = Net.event("EssenceRemoved").OnClientEvent:Connect(function(ids: { number })
		for _, id in ids do
			local drop = drops[id]
			if drop then
				drops[id] = nil
				if drop.visual then
					drop.visual.model:Destroy()
				elseif drop.flight and drop.flight.Parent then
					drop.flight:Destroy()
				end
			end
		end
	end)
	local collected = Net.event("EssenceCollected").OnClientEvent:Connect(function(ids: { number })
		local root = getRoot()
		for _, id in ids do
			local drop = drops[id]
			drops[id] = nil
			if drop and drop.visual then
				if drop.retryAt == 0 then
					Effects.Essence.collect(drop.visual.model, root)
				else
					drop.visual.model:Destroy()
				end
			end
		end
	end)

	local function updateDetailsAndSend(now: number)
		table.clear(pickupIds)
		for id, drop in drops do
			local visual = drop.visual
			if visual then
				local lowDetail = useLowDetail(drop.spawn.position, reduced)
				if visual.lowDetail ~= lowDetail then
					visual.lowDetail = lowDetail
					Effects.Essence.setDetail(visual.model, if lowDetail then "low" else "high")
					refreshParts(visual)
				end
			elseif drop.retryAt == QUEUED then
				if #pickupIds < MAX_COLLECT_IDS then
					drop.retryAt = now + PICKUP_RETRY
					table.insert(pickupIds, id)
				end
			elseif now >= drop.retryAt then
				if drop.flight and drop.flight.Parent then
					drop.flight:Destroy()
				end
				drop.flight = nil
				drop.visual = createVisual(drop.spawn, folder, now, reduced)
			end
		end
		if #pickupIds > 0 then
			collectRemote:FireServer(pickupIds)
		end
	end

	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		elapsed += dt
		table.clear(moveParts)
		table.clear(movePoses)
		local root = if next(drops) ~= nil then getRoot() else nil
		local position = if root then root.Position else Vector3.zero
		local rangeSquared = if state then state.stats.collectRange ^ 2 else 0
		for _, drop in drops do
			local visual = drop.visual
			if not visual then
				continue
			end
			local offset = drop.spawn.position - position
			if root and rangeSquared > 0 and offset:Dot(offset) <= rangeSquared then
				drop.visual = nil
				drop.flight = visual.model
				drop.retryAt = QUEUED
				Effects.Essence.collect(visual.model, root)
			else
				moveVisual(drop, visual, now, reduced, moveParts, movePoses)
			end
		end
		if #moveParts > 0 then
			Workspace:BulkMoveTo(moveParts, movePoses, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if elapsed >= BATCH_INTERVAL then
			elapsed %= BATCH_INTERVAL
			updateDetailsAndSend(now)
		end
	end)

	script.Destroying:Once(function()
		changed:Disconnect()
		spawned:Disconnect()
		removed:Disconnect()
		collected:Disconnect()
		heartbeat:Disconnect()
		folder:Destroy()
		table.clear(drops)
		table.clear(moveParts)
		table.clear(movePoses)
	end)
end

return EssenceController
