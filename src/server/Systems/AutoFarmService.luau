--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local AscensionTree = require(Shared.Config.AscensionTree)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local StateService = require(script.Parent.StateService)

local TICK_INTERVAL = 1
local income: { [string]: { currency: Types.CurrencyId, amount: Types.BigNum } } = {}
for _, node in AscensionTree.nodes do
	local effect = node.effect
	if effect.kind == "autoFarm" then
		income[node.id] = {
			currency = effect.currency,
			amount = BigNum.new(effect.perSecond * TICK_INTERVAL),
		}
	end
end

local AutoFarmService = {}
local stopped = false

local function hasIncome(data: Types.ProfileData): boolean
	for id in data.ascensionTree do
		if income[id] then
			return true
		end
	end
	return false
end

local function grantIncome(data: Types.ProfileData)
	-- Apply every award in one state mutation, including both Essence earnings counters.
	for id in data.ascensionTree do
		local award = income[id]
		if award then
			local currency: Types.CurrencyId = award.currency
			local amount = award.amount
			data.currencies[currency] = BigNum.add(data.currencies[currency], amount)
			if currency == "essence" then
				data.essenceThisAscension = BigNum.add(data.essenceThisAscension, amount)
				data.essenceLifetime = BigNum.add(data.essenceLifetime, amount)
			end
		end
	end
end

function AutoFarmService.init()
	game:BindToClose(function()
		stopped = true
	end)
end

function AutoFarmService.start()
	while not stopped do
		task.wait(TICK_INTERVAL)
		if stopped then
			break
		end
		for _, player in Players:GetPlayers() do
			local data = StateService.get(player)
			if data and hasIncome(data) then
				StateService.mutate(player, grantIncome)
			end
		end
	end
end

return AutoFarmService
