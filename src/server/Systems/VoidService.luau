--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local VoidService = {}
local FEED_INTERVAL = 0.5
local VOID_MATTER: Types.CurrencyId = "voidMatter"
local fedAt: { [Player]: number } = {}
local feedable: { [string]: Types.CurrencyDef } = {}
for _, def in Config.Currencies do
	if table.find(Config.Space.VOID_FEEDABLE, def.id) then
		feedable[def.id] = def
	end
end
local pad: BasePart? = nil

function VoidService.init()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local gain = Net.event("ActivityGain")

	local function feed(player: Player, id: unknown, fraction: unknown, ...: unknown)
		local now = os.clock()
		if player.Parent ~= Players or now - (fedAt[player] or -math.huge) < FEED_INTERVAL then
			return
		end
		fedAt[player] = now
		if
			type(id) ~= "string"
			or type(fraction) ~= "number"
			or (fraction ~= 0.1 and fraction ~= 0.5 and fraction ~= 1)
			or select("#", ...) ~= 0
		then
			return
		end

		local currency = feedable[id]
		local data = state.get(player)
		local stats = state.getStats(player)
		local anchor = pad
		if not currency or not data or not stats or not anchor then
			return
		end
		local character = player.Character
		local root = character and energy.getRoot(character)
		if
			not root
			or not ((root.Position - anchor.Position).Magnitude <= Config.Space.VOID_FEED_RANGE)
		then
			return
		end
		if not data.zones.void_singularity then
			requirements.notify(player, "void_singularity")
			return
		end

		local balance = data.currencies[currency.id]
		local offered = if fraction == 1 then balance else BigNum.mulNum(balance, fraction)
		local counter = Formulas.voidFeedCounter(currency.id)
		local reward, updated =
			Formulas.voidGain(offered, stats.space.voidMult, data.counters[counter])
		if reward.m <= 0 then
			return
		end
		state.mutate(player, function(profile)
			profile.currencies[currency.id] = BigNum.sub(balance, offered)
			profile.counters[counter] = updated
			profile.currencies[VOID_MATTER] = BigNum.add(profile.currencies[VOID_MATTER], reward)
		end)
		gain:FireClient(
			player,
			{ currency = "voidMatter", amount = reward, position = anchor.Position }
		)
	end

	local feeding = Net.event("FeedVoid").OnServerEvent:Connect(feed)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		fedAt[player] = nil
	end)
	game:BindToClose(function()
		feeding:Disconnect()
		leaving:Disconnect()
	end)
end

function VoidService.start()
	local anchor = workspace:WaitForChild("World"):WaitForChild("Pads"):WaitForChild("VoidFeed")
	assert(anchor:IsA("BasePart"), "World.Pads.VoidFeed must be a BasePart")
	pad = anchor
end

return VoidService
