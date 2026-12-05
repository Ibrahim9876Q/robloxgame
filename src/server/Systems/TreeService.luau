--!strict
-- Two trees: the walk-on floor trees (levelled tiles bought in each zone's court) and the
-- Ascension Tree GUI (one-time automation and keep nodes, kept through ascension).
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local AscensionTree = require(Shared.Config.AscensionTree)
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TreePurchase = require(Shared.TreePurchase)
local Types = require(Shared.Types)

type Bucket = { tokens: number, at: number }

local RATE = 8
local BURST = 5
local buckets: { [Player]: Bucket } = {}
local nodes: { [string]: Types.TreeNodeDef } = {}
local lastRow: { [string]: number } = {}
for _, def in Config.Trees do
	nodes[def.id] = def
	lastRow[def.tree] = math.max(lastRow[def.tree] or 0, def.grid.Y)
end
local treeAnchors: Instance? = nil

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
	local energy = require(script.Parent.EnergyService)
	local bought = Net.event("TreeNodeBought")

	local buyingTile = Net.event("BuyTreeNode").OnServerEvent
		:Connect(function(player, id: unknown, amount: unknown, ...: unknown)
			if
				not allow(player)
				or type(id) ~= "string"
				or (amount ~= "one" and amount ~= "max")
				or select("#", ...) ~= 0
			then
				return
			end
			local def = nodes[id]
			local data = state.get(player)
			if not def or not data then
				return
			end
			local anchor = treeAnchors and treeAnchors:FindFirstChild(def.tree)
			local character = player.Character
			local root = character and energy.getRoot(character)
			if not anchor or not anchor:IsA("BasePart") or not root then
				return
			end
			-- The anchor marks row zero at the entrance. Center the purchase range on the plaza.
			local depth = lastRow[def.tree] * Config.Space.TREE_TILE_SPACING.Y
			local center = anchor.Position + anchor.CFrame.LookVector * (depth / 2)
			if not ((root.Position - center).Magnitude <= Config.Space.TREE_BUY_RANGE) then
				return
			end
			local levels, costs = TreePurchase.plan(data, def, amount)
			if levels == 0 then
				return
			end

			local newLevel = (data.trees[id] or 0) + levels
			state.mutate(player, function(profile)
				for _, currency in Config.Currencies do
					local cost = costs[currency.id]
					if cost then
						profile.currencies[currency.id] =
							BigNum.sub(profile.currencies[currency.id], cost)
					end
				end
				profile.trees[id] = newLevel
			end)
			bought:FireClient(player, { id = id, levels = levels, newLevel = newLevel })
		end)

	local buyingAscension = Net.event("BuyAscensionNode").OnServerEvent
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
		buyingTile:Disconnect()
		buyingAscension:Disconnect()
		leaving:Disconnect()
	end)
end

function TreeService.start()
	treeAnchors = workspace:WaitForChild("World"):WaitForChild("Trees")
end

return TreeService
