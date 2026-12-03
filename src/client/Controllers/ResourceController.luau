--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Space = require(Shared.Effects.Space)
local Types = require(Shared.Types)
local WorldContext = require(script.Parent.Parent.UI.WorldContext)

local BATCH_INTERVAL = 0.1
local RETRY_INTERVAL = 0.45
local MAX_COLLECT_IDS = 200
local RENDER_RANGE = 145
local DETAIL_RANGE = 65
local FALL_OFFSET = Vector3.new(-16, 54, 9)
local DRIFT_RATE = 0.4 -- same world-clock phase as NebulaService
local DRAIN_TICKS = 16
local MIN_WISP_SCALE = 0.25

type Emitter = ParticleEmitter | Beam | Trail | Light
type Detail = "full" | "distant" | "reduced"
type Rain = { startedAt: number, landsAt: number }
type Visual =
	{ model: Model, emitters: { Emitter }, scale: number, detail: Detail, falling: boolean }
type Drop = {
	spawn: Types.ResourceSpawn,
	rain: Rain?,
	retryAt: number,
	drainTicks: number,
	visual: Visual?,
}

local ResourceController = {}
local drops: { [number]: Drop } = {}
local folder: Folder

local function positionAt(spawn: Types.ResourceSpawn, travel: number): Vector3
	local velocity = spawn.velocity
	return if velocity then spawn.position + velocity * travel else spawn.position
end

local function starPosition(position: Vector3, rain: Rain, now: number): Vector3
	local progress = math.clamp((now - rain.startedAt) / (rain.landsAt - rain.startedAt), 0, 1)
	return position + FALL_OFFSET * (1 - progress ^ 2)
end

local function createVisual(drop: Drop, position: Vector3, now: number): Visual
	local model = if drop.spawn.kind == "star" then Space.star() else Space.nebulaWisp()
	local rain = drop.rain
	local falling = rain ~= nil and now < rain.landsAt
	if rain then
		model:SetAttribute("LandsAt", rain.landsAt)
		if falling then
			position = starPosition(position, rain, now)
		end
	end
	local emitters: { Emitter } = {}
	for _, child in model:GetDescendants() do
		if
			child:IsA("ParticleEmitter")
			or child:IsA("Beam")
			or child:IsA("Trail")
			or child:IsA("Light")
		then
			if child.Enabled then
				table.insert(emitters, child)
			end
		end
	end
	model:PivotTo(CFrame.new(position))
	model.Parent = folder
	return {
		model = model,
		emitters = emitters,
		scale = model:GetScale(),
		detail = "full",
		falling = falling,
	}
end

local function dropVisual(drop: Drop)
	local visual = drop.visual
	if visual then
		visual.model:Destroy()
		drop.visual = nil
	end
end

local function setDetail(visual: Visual, detail: Detail, kind: Types.ResourceKind)
	if detail == visual.detail then
		return
	end
	visual.detail = detail
	local full = detail == "full"
	local distant = detail == "distant"
	for _, emitter in visual.emitters do
		-- Wisps need their gas silhouette at plaza distance and falling stars
		-- need their trails. Leave distant lights and beams disabled.
		if emitter:IsA("ParticleEmitter") then
			emitter.Enabled = full or (distant and kind == "nebula")
		elseif emitter:IsA("Trail") then
			emitter.Enabled = full or (distant and kind == "star")
		elseif emitter:IsA("Beam") then
			emitter.Enabled = full
		end
		if emitter:IsA("Light") then
			emitter.Enabled = full
		end
	end
end

function ResourceController.init()
	local character = require(script.Parent.CharacterController)
	folder = Instance.new("Folder")
	folder.Name = "LocalSpaceResources"
	folder.Parent = Workspace

	local spawned = Net.event("ResourceSpawned").OnClientEvent
		:Connect(function(batch: { Types.ResourceSpawn }, rain: Rain?)
			for _, spawn in batch do
				if not drops[spawn.id] then
					drops[spawn.id] =
						{ spawn = spawn, rain = rain, retryAt = 0, drainTicks = 0, visual = nil }
				end
			end
		end)
	local removed = Net.event("ResourceRemoved").OnClientEvent:Connect(function(ids: { number })
		local root = character.getRoot(Players.LocalPlayer.Character)
		for _, id in ids do
			local drop = drops[id]
			if drop then
				drops[id] = nil
				local visual = drop.visual
				if visual and drop.spawn.kind == "nebula" then
					Space.collect(visual.model, root, "nebula")
				else
					dropVisual(drop)
				end
			end
		end
	end)
	local collected = Net.event("ResourceCollected").OnClientEvent
		:Connect(function(ids: { number }, kind: Types.ResourceKind)
			local root = character.getRoot(Players.LocalPlayer.Character)
			for _, id in ids do
				local drop = drops[id]
				drops[id] = nil
				if drop and drop.visual then
					Space.collect(drop.visual.model, root, kind)
				end
			end
		end)
	local gain = Net.event("ActivityGain").OnClientEvent
		:Connect(function(payload: { currency: Types.CurrencyId, position: Vector3? })
			if payload.currency ~= "nebulaGas" or not payload.position then
				return
			end
			-- Match the reward position to the drift path, allowing for latency while
			-- the client is already rendering a later point along that path.
			local closest: Drop? = nil
			local bestScore = math.huge
			local travel = math.sin(Workspace:GetServerTimeNow() * DRIFT_RATE) / DRIFT_RATE
			for _, drop in drops do
				local velocity = drop.spawn.velocity
				if drop.spawn.kind ~= "nebula" or not velocity then
					continue
				end
				local offset = payload.position - drop.spawn.position
				local speedSquared = velocity:Dot(velocity)
				local onPath = if speedSquared > 0
					then math.clamp(
						offset:Dot(velocity) / speedSquared,
						-1 / DRIFT_RATE,
						1 / DRIFT_RATE
					)
					else 0
				local pathError = (offset - velocity * onPath).Magnitude
				if pathError <= 0.05 then
					local score = pathError + math.abs(travel - onPath) * 0.001
					if score < bestScore then
						closest, bestScore = drop, score
					end
				end
			end
			if closest then
				closest.drainTicks += 1
				local visual = closest.visual
				if visual then
					local scale = math.max(MIN_WISP_SCALE, 1 - closest.drainTicks / DRAIN_TICKS)
					visual.model:ScaleTo(visual.scale * scale)
				end
			end
		end)

	script.Destroying:Once(function()
		spawned:Disconnect()
		removed:Disconnect()
		collected:Disconnect()
		gain:Disconnect()
		folder:Destroy()
		table.clear(drops)
	end)
end

function ResourceController.start()
	local state = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)
	local collect = Net.event("CollectResource")
	local pending: { number } = table.create(MAX_COLLECT_IDS)
	local elapsed = BATCH_INTERVAL

	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		if next(drops) == nil then
			return
		end
		elapsed += dt
		local now = Workspace:GetServerTimeNow()
		local travel = math.sin(now * DRIFT_RATE) / DRIFT_RATE
		local scan = elapsed >= BATCH_INTERVAL
		if scan then
			elapsed %= BATCH_INTERVAL
			table.clear(pending)
			local snapshot = state.get()
			local root = character.getRoot(Players.LocalPlayer.Character)
			local camera = Workspace.CurrentCamera
			local reduced = snapshot ~= nil and snapshot.data.settings.reducedEffects
			local onStarfall = root ~= nil and WorldContext.inZone(root.Position, "starfall_isle")
			local onNebula = root ~= nil and WorldContext.inZone(root.Position, "nebula_drift")
			for id, drop in drops do
				local spawn = drop.spawn
				local position = positionAt(spawn, travel)
				local distance = if camera
					then (camera.CFrame.Position - position).Magnitude
					else math.huge
				local onIsland = if spawn.kind == "star" then onStarfall else onNebula
				if onIsland or distance <= RENDER_RANGE then
					local visual = drop.visual or createVisual(drop, position, now)
					if not drop.visual then
						drop.visual = visual
						if drop.drainTicks > 0 then
							visual.model:ScaleTo(
								visual.scale
									* math.max(MIN_WISP_SCALE, 1 - drop.drainTicks / DRAIN_TICKS)
							)
						end
					end
					local detail: Detail = if reduced
						then "reduced"
						elseif distance > DETAIL_RANGE then "distant"
						else "full"
					setDetail(visual, detail, spawn.kind)
				else
					dropVisual(drop)
				end
				if
					spawn.kind == "star"
					and root
					and snapshot
					and onStarfall
					and snapshot.data.zones.starfall_isle
					and drop.rain
					and now >= drop.rain.landsAt
					and now >= drop.retryAt
					and #pending < MAX_COLLECT_IDS
					and (root.Position - position).Magnitude <= snapshot.stats.collectRange
				then
					table.insert(pending, id)
					drop.retryAt = now + RETRY_INTERVAL
				end
			end
			if #pending > 0 then
				collect:FireServer(pending)
			end
		end

		for _, drop in drops do
			local visual = drop.visual
			if not visual then
				continue
			end
			if drop.spawn.kind == "nebula" then
				visual.model:PivotTo(CFrame.new(positionAt(drop.spawn, travel)))
			elseif visual.falling and drop.rain then
				visual.model:PivotTo(CFrame.new(starPosition(drop.spawn.position, drop.rain, now)))
				visual.falling = now < drop.rain.landsAt
			end
		end
	end)
	script.Destroying:Once(function()
		heartbeat:Disconnect()
	end)
end

return ResourceController
