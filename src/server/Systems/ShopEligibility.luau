--!strict
local PolicyService = game:GetService("PolicyService")
local Shop = require(game:GetService("ReplicatedStorage").Shared.Config.Shop)

type Check = { allowed: boolean?, retryAt: number }
local checks: { [Player]: Check } = {}
local ShopEligibility = {}

function ShopEligibility.attach(player: Player)
	checks[player] = { allowed = nil, retryAt = 0 }
	player:SetAttribute(Shop.RUNE_ODDS_POLICY_ATTRIBUTE, nil)
end

function ShopEligibility.remove(player: Player)
	checks[player] = nil
end

function ShopEligibility.allowsRuneOdds(player: Player): boolean
	local check = checks[player]
	return check ~= nil and check.allowed == true
end

function ShopEligibility.tick(now: number)
	for player, check in checks do
		if check.allowed == nil and now >= check.retryAt then
			check.retryAt = math.huge
			task.spawn(function()
				local ok, policy =
					pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
				if checks[player] ~= check then
					return
				end
				if
					ok
					and typeof(policy) == "table"
					and typeof(policy.ArePaidRandomItemsRestricted) == "boolean"
				then
					check.allowed = not policy.ArePaidRandomItemsRestricted
					player:SetAttribute(Shop.RUNE_ODDS_POLICY_ATTRIBUTE, check.allowed)
				else
					check.retryAt = os.clock() + Shop.POLICY_RETRY_INTERVAL
				end
			end)
		end
	end
end

return ShopEligibility
