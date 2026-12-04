--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Achievements = require(Shared.Config.Achievements)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local StateService = require(script.Parent.StateService)

local AchievementsService = {}

local function update(player: Player)
	local data = StateService.get(player)
	if not data or player.Parent ~= Players then
		return
	end
	local levels: { [string]: number }? = nil
	for _, def in Achievements.Definitions do
		local current = data.achievements[def.id] or 0
		if current < Achievements.maxLevel(def) then
			local progress = Formulas.achievementProgress(data, def.id)
			local level = Formulas.achievementLevel(def, progress, current)
			if level > current then
				local changes = levels or {}
				changes[def.id] = level
				levels = changes
			end
		end
	end

	local ascensions = data.ascensions
	local tracked = data.counters.ascensionsTracked or 0
	local ascensionsChanged = ascensions ~= tracked
	if not levels and not ascensionsChanged then
		return
	end
	StateService.mutate(player, function(profile)
		if ascensionsChanged then
			profile.counters.ascensionsTracked = ascensions
			profile.counters.ascensionsLifetime = (profile.counters.ascensionsLifetime or 0)
				+ math.max(0, ascensions - tracked)
		end
		if levels then
			for id, level in levels do
				profile.achievements[id] = level
			end
		end
	end)
	if levels then
		Net.event("AchievementsChanged"):FireClient(player, table.clone(data.achievements))
	end
end

function AchievementsService.init()
	Net.setupServer()
	local loaded = StateService.loaded:Connect(update)
	local changed = StateService.changed:Connect(update)
	game:BindToClose(function()
		loaded:Disconnect()
		changed:Disconnect()
	end)
end

function AchievementsService.start() end

return AchievementsService
