--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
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
	local buying = Net.event("BuyTreeNode").OnServerEvent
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
	local leaving = Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
	game:BindToClose(function()
		buying:Disconnect()
		leaving:Disconnect()
	end)
end

function TreeService.start()
	treeAnchors = workspace:WaitForChild("World"):WaitForChild("Trees")
end

return TreeService
