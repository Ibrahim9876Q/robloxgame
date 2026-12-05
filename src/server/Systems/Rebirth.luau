--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local ProfileSchema = require(Shared.ProfileSchema)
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

	local data = StateService.get(player)
	if not data or not ProfileSchema.isWhole(data.rebirthsLifetime + 1) then
		return
	end
	local requirement = Formulas.rebirthRequirement(data.rebirths)
	if not StateService.canAfford(player, "essence", requirement) then
		Net.event("Notify"):FireClient(player, {
			text = `Hold {BigNum.format(requirement)} Essence to Rebirth.`,
			kind = "error",
		})
		return
	end

	local result: Types.RebirthResult? = nil
	StateService.mutate(player, function(profile)
		Formulas.applyRebirth(profile)
		result = {
			rebirths = profile.rebirths,
			multiplier = Formulas.rebirthMultiplier(profile.rebirths),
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
