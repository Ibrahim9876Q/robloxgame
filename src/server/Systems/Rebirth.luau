--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local StateService = require(script.Parent.StateService)

local Rebirth = {}
local requestedAt: { [Player]: number } = {}

local function request(player: Player, ...: unknown)
	local now = os.clock()
	if
		player.Parent ~= Players
		or now - (requestedAt[player] or -math.huge) < Config.Rebirth.requestInterval
	then
		return
	end
	requestedAt[player] = now
	if select("#", ...) ~= 0 then
		return
	end

	local stats = StateService.getStats(player)
	if not stats then
		return
	end
	local count, points = stats.rebirthCount, stats.rebirthPointGain
	if count == 0 then
		local data = StateService.get(player)
		local text = if data and data.rebirthsLifetime >= Config.Rebirth.maxCount
			then "You have reached the Rebirth limit."
			else `Hold {BigNum.format(stats.rebirthRequirement)} Essence to Rebirth.`
		Net.event("Notify"):FireClient(player, {
			text = text,
			kind = "error",
		})
		return
	end

	local result: Types.RebirthResult? = nil
	StateService.mutate(player, function(profile)
		Formulas.applyRebirth(profile, count, points)
		result = {
			count = count,
			rebirths = profile.rebirths,
			rebirthsLifetime = profile.rebirthsLifetime,
			points = points,
		}
	end)
	if result then
		StateService.progressReset:Fire(player, "rebirth")
		Net.event("Rebirthed"):FireClient(player, result)
	end
end

function Rebirth.init()
	Net.setupServer()
	local requested = Net.event("Rebirth").OnServerEvent:Connect(request)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		requestedAt[player] = nil
	end)
	game:BindToClose(function()
		requested:Disconnect()
		leaving:Disconnect()
	end)
end

function Rebirth.start() end

return Rebirth
