--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local AscensionTree = require(Shared.Config.AscensionTree)
local BigNum = require(Shared.Util.BigNum)
local Net = require(Shared.Net)
local TreePurchase = require(Shared.TreePurchase)
local Types = require(Shared.Types)

type Bucket = { tokens: number, at: number }

local RATE = 8
local BURST = 5
local buckets: { [Player]: Bucket } = {}

local TreeService = {}

local function allow(player: Player): boolean
	if player.Parent ~= Players then
		return false
	end
	local now = os.clock()
	local bucket = buckets[player]
	if not bucket then
		bucket = { tokens = BURST, at = now }
		buckets[player] = bucket
	end
	bucket.tokens = math.min(BURST, bucket.tokens + (now - bucket.at) * RATE)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function TreeService.init()
	local state = require(script.Parent.StateService)
	local bought = Net.event("TreeNodeBought")
	local buying = Net.event("BuyTreeNode").OnServerEvent
		:Connect(function(player, id: unknown, ...: unknown)
			if not allow(player) or type(id) ~= "string" or select("#", ...) ~= 0 then
				return
			end
			local def = AscensionTree.byId[id]
			local data = state.get(player)
			if
				not def
				or not data
				or data.ascensionTree[id]
				or not TreePurchase.ascensionNodeUnlocked(data, def)
			then
				return
			end
			local currency: Types.CurrencyId = def.cost.currency
			local cost = BigNum.new(def.cost.amount)
			if BigNum.lt(data.currencies[currency], cost) then
				return
			end

			local purchased = false
			state.mutate(player, function(profile)
				profile.currencies[currency] = BigNum.sub(profile.currencies[currency], cost)
				profile.ascensionTree[id] = true
				purchased = true
			end)
			if purchased then
				bought:FireClient(player, { id = id, levels = 1, newLevel = 1 })
			end
		end)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
	game:BindToClose(function()
		buying:Disconnect()
		leaving:Disconnect()
	end)
end

function TreeService.start() end

return TreeService
