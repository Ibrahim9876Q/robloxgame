--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Types = require(ReplicatedStorage.Shared.Types)
local Ambient = require(ReplicatedStorage.Shared.Effects.Ambient)
local Burst = require(ReplicatedStorage.Shared.Effects.Burst)
local FlameBody = require(ReplicatedStorage.Shared.Effects.FlameBody)

local WorldFxController = {}

type Builder = (BasePart, Color3, boolean) -> Part
type Style = { build: Builder, color: Color3 }
type Record = {
	style: Style,
	effect: BasePart?,
	distance: number,
	gate: string?,
}

local zones: { [string]: Color3 } = {}
for _, zone in Config.Zones do
	zones[zone.id] = zone.accent
end
local fields: { [string]: Style } = {}
for _, field in Config.Fields do
	fields[field.id] = { build = Ambient.field, color = zones[field.zone] }
end
local pads: { [string]: Style } = {
	RuneAltar = { build = Ambient.rune, color = zones.rune_sanctum },
	EnergyPad = { build = Ambient.energy, color = zones.storm_spire },
	TitleShrine = { build = Ambient.shrine, color = zones.aura_shrine },
}
local ascend: Style = { build = Ambient.ascend, color = Config.Currencies[2].color }

local function reset(record: Record)
	local effect = record.effect
	if effect then
		record.effect = nil
		effect:Destroy()
	end
end

function WorldFxController.init() end

function WorldFxController.start()
	FlameBody.prepare()
	local StateController = require(script.Parent.StateController)
	local snapshot: Types.ClientState? = StateController.get()
	local reduced = snapshot ~= nil and snapshot.data.settings.reducedEffects
	local records: { [BasePart]: Record } = {}
	local connections: { RBXScriptConnection } = {}
	local world: Instance? = nil

	local function track(instance: Instance)
		if not instance:IsA("BasePart") or records[instance] then
			return
		end
		local parent = instance.Parent
		if not parent then
			return
		end
		local style: Style?
		local gateName: string?
		local distance = 165
		if parent.Parent == world then
			if parent.Name == "Fields" then
				style = fields[instance.Name]
				distance += math.max(instance.Size.X, instance.Size.Z) * 0.5
			elseif parent.Name == "Pads" then
				style = pads[instance.Name]
			elseif parent.Name == "Boards" and instance.Name == "Ascend" then
				style = ascend
			end
		elseif instance.Name == "Barrier" and parent:IsA("Model") then
			local gateFolder = parent.Parent
			local color = zones[parent.Name]
			if
				gateFolder
				and gateFolder.Name == "Gates"
				and gateFolder.Parent == world
				and color
			then
				style = { build = Ambient.barrier, color = color }
				gateName = parent.Name
			end
		end
		if style then
			records[instance] = { style = style, distance = distance, gate = gateName }
		end
	end

	local function refresh()
		local camera = Workspace.CurrentCamera
		local state = snapshot
		if not camera then
			return
		end
		local cameraPosition = camera.CFrame.Position
		for anchor, record in records do
			local gate = record.gate
			local gateOpen = gate ~= nil
				and ((state ~= nil and state.data.zones[gate] == true) or not anchor.CanCollide)
			local offset = cameraPosition - anchor.Position
			local distance = record.distance + (if record.effect then 28 else 0)
			if gateOpen or offset:Dot(offset) > distance * distance then
				reset(record)
			elseif not record.effect then
				record.effect = record.style.build(anchor, record.style.color, reduced)
			end
		end
	end

	local function bind(newWorld: Instance?)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		for _, record in records do
			reset(record)
		end
		table.clear(records)
		world = newWorld
		if not newWorld then
			return
		end

		table.insert(connections, newWorld.DescendantAdded:Connect(track))
		table.insert(
			connections,
			newWorld.DescendantRemoving:Connect(function(instance)
				if instance:IsA("BasePart") then
					local record = records[instance]
					if record then
						records[instance] = nil
						reset(record)
					end
				end
			end)
		)
		for _, name in { "Fields", "Pads", "Boards", "Gates" } do
			local container = newWorld:FindFirstChild(name)
			if container then
				for _, child in container:GetChildren() do
					if name == "Gates" then
						local barrier = child:FindFirstChild("Barrier")
						if barrier then
							track(barrier)
						end
					else
						track(child)
					end
				end
			end
		end
		refresh()
	end

	local added = Workspace.ChildAdded:Connect(function(child: Instance)
		if child ~= world and child.Name == "World" then
			bind(child)
		end
	end)
	local removing = Workspace.ChildRemoved:Connect(function(child)
		if child == world then
			bind(Workspace:FindFirstChild("World"))
		end
	end)
	local changed = StateController.changed:Connect(function(state: Types.ClientState)
		snapshot = state
		local setting = state.data.settings.reducedEffects
		if setting ~= reduced then
			reduced = setting
			for _, record in records do
				reset(record)
			end
		end
		refresh()
	end)

	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.22 then
			elapsed = 0
			refresh()
		end
	end)

	local active = true
	local rewards: { RBXScriptConnection } = {}
	script.Destroying:Once(function()
		active = false
		added:Disconnect()
		removing:Disconnect()
		changed:Disconnect()
		heartbeat:Disconnect()
		for _, reward in rewards do
			reward:Disconnect()
		end
		bind(nil)
	end)

	local ascended = Net.event("Ascended")
	local transcended = Net.event("Transcended")
	if not active then
		return
	end
	table.insert(
		rewards,
		ascended.OnClientEvent:Connect(function(payload: { tier: number })
			local character = Players.LocalPlayer.Character
			if character then
				Burst.ascend(character, payload.tier)
			end
		end)
	)
	table.insert(
		rewards,
		transcended.OnClientEvent:Connect(function()
			local character = Players.LocalPlayer.Character
			if character then
				Burst.transcend(character)
			end
		end)
	)

	local first = Workspace:WaitForChild("World", 15)
	if active and not world and first and first.Parent == Workspace then
		bind(first)
	end
end

return WorldFxController
