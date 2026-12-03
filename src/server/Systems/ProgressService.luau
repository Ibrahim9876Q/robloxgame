--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local ProgressService = {}
local SELECT_INTERVAL = 0.4
local selectedAt: { [Player]: number } = {}
local previouslyUnlocked: { [Player]: number } = {}
local classes: { [string]: Types.ClassDef } = {}
for _, def in Config.Classes do
	classes[def.id] = def
end

function ProgressService.altarUnlocked(player: Player, altarId: string): boolean
	local data = require(script.Parent.StateService).get(player)
	return data ~= nil and Formulas.altarUnlocked(data, altarId)
end

function ProgressService.init()
	local state = require(script.Parent.StateService)
	local zoneUnlocked = Net.event("ZoneUnlocked")
	local classChanged = Net.event("ClassChanged")
	local notify = Net.event("Notify")

	local function checkAltars(player: Player, data: Types.PlayerData)
		local previous = previouslyUnlocked[player]
		local current = 0
		for _, def in Config.RuneAltars do
			local _, _, met = Formulas.requirementProgress(data, def.requirement)
			if met then
				local flag = bit32.lshift(1, def.order - 1)
				current = bit32.bor(current, flag)
				if previous and bit32.band(previous, flag) == 0 then
					notify:FireClient(
						player,
						{ text = `{def.name} altar unlocked.`, kind = "rare", color = def.color }
					)
				end
			end
		end
		previouslyUnlocked[player] = current
	end

	local function check(player: Player)
		local data = state.get(player)
		if not data or player.Parent ~= Players then
			return
		end
		checkAltars(player, data)

		local zonesReady: { Types.ZoneDef }? = nil
		local classesReady: { Types.ClassDef }? = nil
		for _, def in Config.Zones do
			if not data.zones[def.id] then
				local _, _, met = Formulas.requirementProgress(data, def.requirement)
				if met then
					local ready = zonesReady or {}
					table.insert(ready, def)
					zonesReady = ready
				end
			end
		end
		for _, def in Config.Classes do
			if not data.classes[def.id] then
				local _, _, met = Formulas.requirementProgress(data, def.requirement)
				if met then
					local ready = classesReady or {}
					table.insert(ready, def)
					classesReady = ready
				end
			end
		end
		if not zonesReady and not classesReady then
			return
		end

		state.mutate(player, function(profile)
			if zonesReady then
				for _, def in zonesReady do
					profile.zones[def.id] = true
				end
			end
			if classesReady then
				for _, def in classesReady do
					profile.classes[def.id] = true
				end
			end
		end)

		if zonesReady then
			for _, def in zonesReady do
				zoneUnlocked:FireClient(player, def.id)
				notify:FireClient(
					player,
					{ text = `{def.name} unlocked.`, kind = "rare", color = def.accent }
				)
			end
		end
		if classesReady then
			for _, def in classesReady do
				classChanged:FireClient(player, def.id, true)
				notify:FireClient(
					player,
					{ text = `{def.name} class unlocked.`, kind = "rare", color = def.primary }
				)
			end
		end
	end

	local function selectClass(player: Player, id: unknown, ...: unknown)
		local now = os.clock()
		if
			player.Parent ~= Players
			or now - (selectedAt[player] or -math.huge) < SELECT_INTERVAL
		then
			return
		end
		selectedAt[player] = now
		if type(id) ~= "string" or select("#", ...) ~= 0 then
			return
		end
		local def = classes[id]
		local data = state.get(player)
		if not def or not data or data.classId == def.id or not data.classes[def.id] then
			return
		end
		state.mutate(player, function(profile)
			profile.classId = def.id
		end)
		classChanged:FireClient(player, def.id, false)
	end

	local loaded = state.loaded:Connect(check)
	local changed = state.changed:Connect(check)
	local selecting = Net.event("SelectClass").OnServerEvent:Connect(selectClass)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		selectedAt[player] = nil
		previouslyUnlocked[player] = nil
	end)
	game:BindToClose(function()
		loaded:Disconnect()
		changed:Disconnect()
		selecting:Disconnect()
		leaving:Disconnect()
	end)
end

function ProgressService.start() end

return ProgressService
