--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)

local SolarService = {}
local stopped = false
local TICK_SECONDS = 1

function SolarService.init()
	game:BindToClose(function()
		stopped = true
	end)
end

function SolarService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local pad = workspace:WaitForChild("World"):WaitForChild("Pads"):WaitForChild("SolarFocus")
	assert(pad:IsA("BasePart"), "World.Pads.SolarFocus must be a BasePart")
	local gain = Net.event("ActivityGain")
	while not stopped do
		task.wait(TICK_SECONDS)
		if stopped then
			break
		end
		for _, player in Players:GetPlayers() do
			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			if data and stats and character and energy.isStandingOnPad(character, pad) then
				if not data.zones.solar_array then
					requirements.notify(player, "solar_array")
					continue
				end
				local amount = stats.space.solarPerSecond
				state.addCurrency(player, "solarFlux", amount)
				gain:FireClient(
					player,
					{ currency = "solarFlux", amount = amount, position = pad.Position }
				)
			end
		end
	end
end

return SolarService
