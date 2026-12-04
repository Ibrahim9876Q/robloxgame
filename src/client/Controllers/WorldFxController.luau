--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Ambient = require(Shared.Effects.Ambient)
local Burst = require(Shared.Effects.Burst)
local FlameBody = require(Shared.Effects.FlameBody)
local Motion = require(Shared.Effects.Motion)
local Runes = require(Shared.Effects.Runes)
local Spectacle = require(Shared.Effects.WorldSpectacle)
local StationFx = require(Shared.Effects.StationFx)
local WorldHardware = require(Shared.Effects.WorldHardware)
local WorldMotion = require(Shared.Effects.WorldMotion)
local TaggedMotion = require(Shared.Effects.Atmosphere.TaggedMotion)

local WorldFxController = {}
type Builder = (BasePart, Color3, boolean) -> Part
type Style = { build: Builder, color: Color3 }
type Record = {
	style: Style?,
	altar: Types.RuneAltarDef?,
	effect: BasePart?,
	distance: number,
	floor: number,
	unlocked: boolean?,
	model: Model?,
}

local zones: { [string]: Color3 } = {}
for _, zone in Config.Zones do
	zones[zone.id] = zone.accent
end
local altars: { [string]: Types.RuneAltarDef } = {}
for _, def in Config.RuneAltars do
	altars[def.id] = def
end
local fields: { [string]: Style } = {}
for _, field in Config.Fields do
	fields[field.id] = { build = Ambient.field, color = zones[field.zone] }
end
fields.star_field = { build = Ambient.field, color = zones.starfall_isle }
fields.nebula_field = { build = Ambient.field, color = zones.nebula_drift }
local pads: { [string]: Style } = {
	EnergyPad = { build = Ambient.energy, color = zones.storm_spire },
	TitleRoll = { build = StationFx.roll, color = zones.aura_shrine },
	GalaxyFeed = { build = Spectacle.dome, color = zones.starfall_isle },
	SolarFocus = { build = Spectacle.dome, color = zones.solar_array },
	VoidFeed = { build = Spectacle.dome, color = zones.void_singularity },
}
local skyZones: { [string]: boolean } = {
	pale_hollow = true,
	starfall_isle = true,
	lunar_crater = true,
	nebula_drift = true,
	comet_reach = true,
	solar_array = true,
	void_singularity = true,
	constellation_peak = true,
}
local boardColors: { [string]: Color3 } = {
	Ascend = Config.Currencies[2].color,
	Galaxy = zones.starfall_isle,
	VoidFeed = zones.void_singularity,
	Classes = zones.aura_shrine,
	Rarities = zones.aura_shrine,
}
local liftColors = { zones.pale_hollow, Config.Currencies[2].color, zones.astral_field }

local function buildAscend(anchor: BasePart, color: Color3, reduced: boolean): Part
	local frame = Spectacle.board(anchor, color, reduced)
	local beacon = Ambient.ascend(anchor, color, reduced)
	beacon.Parent = frame
	return frame
end

local function reset(record: Record)
	local effect = record.effect
	if effect then
		record.effect = nil
		if record.altar and effect:IsA("Part") then
			Runes.stop(effect)
		end
		effect:Destroy()
	end
end

function WorldFxController.init() end

function WorldFxController.start()
	FlameBody.prepare()
	local player = Players.LocalPlayer
	local StateController = require(script.Parent.StateController)
	local snapshot: Types.ClientState? = StateController.get()
	local reduced = snapshot ~= nil and snapshot.data.settings.reducedEffects
	Motion.setReducedEffects(reduced)
	local clearWorldMotion = WorldMotion.start(function()
		return reduced
	end)
	local scanMotion, animateMotion, closeTaggedMotion = TaggedMotion.track()
	local records: { [BasePart]: Record } = {}
	local connections: { RBXScriptConnection } = {}
	local world: Instance? = nil
	local geometry: Instance?
	local updateHardware: ((Vector3, number, boolean) -> ())?
	local closeHardware: (() -> ())?

	local function track(instance: Instance)
		if not instance:IsA("BasePart") or records[instance] then
			return
		end
		local parent = instance.Parent
		if not parent or parent.Parent ~= world then
			return
		end
		local style: Style?
		local altar: Types.RuneAltarDef?
		local distance = 105
		if parent.Name == "RuneAltars" then
			altar = altars[instance.Name]
			distance = 132
		elseif parent.Name == "Lifts" then
			local target = instance:GetAttribute("To")
			if typeof(target) == "number" then
				style = { build = StationFx.lift, color = liftColors[target] or liftColors[1] }
			end
			distance = 170
		elseif parent.Name == "Fields" then
			style = fields[instance.Name]
			distance = math.max(instance.Size.X, instance.Size.Z) * 0.5 + 66
		elseif parent.Name == "Pads" then
			style = pads[instance.Name]
		elseif parent.Name == "Boards" and boardColors[instance.Name] then
			style = {
				build = if instance.Name == "Ascend" then buildAscend else Spectacle.board,
				color = boardColors[instance.Name],
			}
			distance = 72
		elseif parent.Name == "Zones" and skyZones[instance.Name] then
			style = { build = Spectacle.sky, color = zones[instance.Name] }
			distance = 162
		elseif parent.Name == "Void" and instance.Name == "Singularity" then
			style = { build = Spectacle.voidOrb, color = zones.void_singularity }
			distance = 190
		end
		if style or altar then
			local taggedFloor = instance:GetAttribute("Floor")
			records[instance] = {
				style = style,
				altar = altar,
				distance = distance,
				floor = if typeof(taggedFloor) == "number"
					then taggedFloor
					else Motion.floor(instance.Position.Y),
			}
		end
	end

	local function refresh()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local cameraPosition = camera.CFrame.Position
		scanMotion(cameraPosition, reduced)
		local character = player.Character
		local root = character and character.PrimaryPart
		local floor = Motion.floor(if root then root.Position.Y else cameraPosition.Y)
		if updateHardware then
			updateHardware(cameraPosition, floor, reduced)
		end
		for anchor, record in records do
			local offset = cameraPosition - anchor.Position
			local distance = record.distance + (if record.effect then 16 else 0)
			local visible = record.floor == floor and offset:Dot(offset) <= distance * distance
			local altar = record.altar
			if altar then
				local unlocked = altar.requirement.kind == "free"
				if snapshot and not unlocked then
					local _, _, met = Formulas.requirementProgress(snapshot.data, altar.requirement)
					unlocked = met
				end
				if (snapshot or unlocked) and record.unlocked ~= unlocked then
					if record.unlocked == false and unlocked and visible then
						Runes.unlock(anchor, altar.color)
					end
					record.unlocked = unlocked
					reset(record)
				end
				if visible then
					local cached = record.model
					local found = if cached and cached.Parent
						then cached
						elseif geometry then geometry:FindFirstChild(altar.name, true)
						else nil
					local model = if found and found:IsA("Model") then found else nil
					if model ~= record.model then
						record.model = model
						reset(record)
					end
					if not record.effect then
						record.effect = Runes.idle(anchor, altar, reduced, not unlocked, model)
					end
				else
					reset(record)
				end
			elseif not visible then
				reset(record)
			elseif not record.effect and record.style then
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
		if closeHardware then
			closeHardware()
			updateHardware, closeHardware = nil, nil
		end
		world = newWorld
		geometry = newWorld and newWorld:FindFirstChild("Geometry")
		if not newWorld then
			return
		end
		updateHardware, closeHardware = WorldHardware.track(newWorld)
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
		for _, name in { "Fields", "Pads", "Boards", "RuneAltars", "Zones", "Void", "Lifts" } do
			local container = newWorld:FindFirstChild(name)
			if container then
				for _, child in container:GetChildren() do
					track(child)
				end
			end
		end
		refresh()
	end

	local added = Workspace.ChildAdded:Connect(function(child)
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
			Motion.setReducedEffects(reduced)
			for _, record in records do
				reset(record)
			end
		end
	end)
	local nextScan = 0
	Motion.watch(script, 0, function(time)
		if time >= nextScan then
			nextScan = time + 0.2
			task.defer(refresh)
		end
		animateMotion(time, reduced or Workspace.CurrentCamera == nil)
	end)
	bind(Workspace:FindFirstChild("World"))

	local active = true
	local rewards: { RBXScriptConnection } = {}
	script.Destroying:Once(function()
		active = false
		added:Disconnect()
		removing:Disconnect()
		changed:Disconnect()
		Motion.unwatch(script)
		clearWorldMotion()
		closeTaggedMotion()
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
			local character = player.Character
			if character then
				Burst.ascend(character, payload.tier)
			end
		end)
	)
	table.insert(
		rewards,
		transcended.OnClientEvent:Connect(function()
			local character = player.Character
			if character then
				Burst.transcend(character)
			end
		end)
	)
end

return WorldFxController
