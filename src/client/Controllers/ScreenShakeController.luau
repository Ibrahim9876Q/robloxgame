--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Shop = require(Shared.Config.Shop)
local Types = require(Shared.Types)
local EffectsMotion = require(Shared.Effects.Motion)

local UI = script.Parent.Parent.UI
local ScreenShake = require(UI.ScreenShake)
local Scope = require(UI.Scope)
local RollSession = require(UI.RollSession)
local Theme = require(UI.Theme)

local ScreenShakeController = {}
type PendingPass = { expiresAt: number, promptSucceeded: boolean }
local pendingPasses: { [string]: PendingPass } = {}
local comboRanks: { [string]: number } = {}
for index, def in Config.COMBO_RANKS do
	comboRanks[def.rank] = index
end

type Upgrade = { levels: number, amount: Types.UpgradeBuyAmount? }
type Galaxy = { evolved: boolean?, stardustSpent: Types.BigNum? }
type Comet = { phase: string, by: Player? }
type Activity = { currency: Types.CurrencyId, amount: Types.BigNum }
type Ascend = { tier: number }

function ScreenShakeController.expectPass(key: string)
	-- Intent only prevents treating the initial ownership sync as a purchase.
	pendingPasses[key] = { expiresAt = os.clock() + 120, promptSucceeded = false }
end

local function rankOf(player: Player): number
	local rank = player:GetAttribute("ComboRank")
	return if typeof(rank) == "string" then comboRanks[rank] or 1 else 1
end

local function milestoneUnlocked(before: Types.PlayerData, after: Types.PlayerData): boolean
	for _, altar in Config.RuneAltars do
		if
			Formulas.altarUnlocked(after, altar.id) and not Formulas.altarUnlocked(before, altar.id)
		then
			return true
		end
	end
	if after.runesOpenedTotal <= before.runesOpenedTotal then
		return false
	end
	for _, milestone in Config.RuneMilestones do
		if milestone.kind == "unlockRune" then
			local earlier = before.runeAltars[milestone.altar]
			local later = after.runeAltars[milestone.altar]
			if
				later
				and later.opened >= milestone.opened
				and (not earlier or earlier.opened < milestone.opened)
			then
				return true
			end
		end
	end
	return false
end

function ScreenShakeController.init() end

function ScreenShakeController.start()
	local player = Players.LocalPlayer
	local scope = Scope.new(script)
	local previous: Types.PlayerData? = nil
	local achievements: { [string]: number }? = nil
	local lastPickup, lastActivity = -math.huge, -math.huge
	local lastRank = rankOf(player)
	local lastRobuxSpent = player:GetAttribute("RobuxSpent")

	scope.state(function(state)
		local before = previous
		local after = state.data
		previous = after
		if not before then
			achievements = table.clone(after.achievements)
			return
		end
		if after.tokens < before.tokens then
			ScreenShake.action("shop")
		end
		if milestoneUnlocked(before, after) then
			ScreenShake.action("unlock")
		end
	end)

	scope.add(player:GetAttributeChangedSignal("RobuxSpent"):Connect(function()
		local spent = player:GetAttribute("RobuxSpent")
		if
			typeof(spent) == "number"
			and typeof(lastRobuxSpent) == "number"
			and spent > lastRobuxSpent
		then
			ScreenShake.action("shop")
		end
		lastRobuxSpent = spent
	end))
	local passKeys: { [number]: string } = {}
	local function confirmPass(key: string, attribute: string)
		local request = pendingPasses[key]
		if not request then
			return
		end
		if os.clock() > request.expiresAt then
			pendingPasses[key] = nil
		elseif request.promptSucceeded and player:GetAttribute(attribute) == true then
			pendingPasses[key] = nil
			ScreenShake.action("shop")
		end
	end
	for _, pass in Shop.Passes do
		if pass.id then
			local key, attribute = pass.key, "ShopPass_" .. pass.key
			passKeys[pass.id] = key
			scope.add(player:GetAttributeChangedSignal(attribute):Connect(function()
				confirmPass(key, attribute)
			end))
		end
	end
	scope.add(
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(buyer, passId, purchased)
			local key = passKeys[passId]
			local request = if key then pendingPasses[key] else nil
			if buyer ~= player or not key or not request then
				return
			end
			if purchased then
				request.promptSucceeded = true
				confirmPass(key, "ShopPass_" .. key)
			else
				pendingPasses[key] = nil
			end
		end)
	)
	scope.add(player:GetAttributeChangedSignal("ComboRank"):Connect(function()
		local rank = rankOf(player)
		if rank > lastRank then
			ScreenShake.action(if rank >= 6 then "comboHigh" else "combo")
		end
		lastRank = rank
	end))
	scope.add(RollSession.revealed:Connect(function(result)
		local title = Theme.titles[result.titleId]
		if result.isNew and title then
			ScreenShake.titleOdds(title.chance, title.primary)
		end
	end))
	scope.add(Net.event("UpgradeBought").OnClientEvent:Connect(function(purchase: Upgrade)
		ScreenShake.action(
			if purchase.amount == "max" or purchase.levels > 1 then "upgradeMax" else "upgrade"
		)
	end))
	scope.add(Net.event("TreeNodeBought").OnClientEvent:Connect(function()
		ScreenShake.action("tree")
	end))

	local function removeLegacyShake()
		-- The old prestige effect keys its camera-only callback to Burst itself.
		-- Its shockwaves and particles have their own separate owners.
		task.defer(EffectsMotion.unwatch, Shared.Effects.Burst)
	end
	scope.add(Net.event("Rebirthed").OnClientEvent:Connect(function()
		ScreenShake.action("rebirth")
	end))
	scope.add(Net.event("Ascended").OnClientEvent:Connect(function(result: Ascend)
		removeLegacyShake()
		ScreenShake.action("ascend", Theme.tier(result.tier).color)
	end))
	scope.add(Net.event("Transcended").OnClientEvent:Connect(function()
		removeLegacyShake()
		ScreenShake.action("transcend", Theme.currencies.aether.color)
	end))
	scope.add(Net.event("ZoneUnlocked").OnClientEvent:Connect(function()
		ScreenShake.action("unlock")
	end))
	scope.add(Net.event("ClassChanged").OnClientEvent:Connect(function(_, unlockedNew: boolean)
		if unlockedNew then
			ScreenShake.action("unlock")
		end
	end))
	scope.add(Net.event("GalaxyChanged").OnClientEvent:Connect(function(result: Galaxy)
		if result.evolved then
			ScreenShake.action("galaxyEvolve")
		elseif result.stardustSpent and result.stardustSpent.m > 0 then
			ScreenShake.action("galaxyFeed")
		end
	end))
	scope.add(Net.event("CometEvent").OnClientEvent:Connect(function(result: Comet)
		if result.phase == "claimed" and result.by == player then
			ScreenShake.action("comet")
		end
	end))
	scope.add(
		Net.event("AchievementsChanged").OnClientEvent
			:Connect(function(levels: { [string]: number })
				local last = achievements
				if last then
					for id, level in levels do
						if level > (last[id] or 0) then
							ScreenShake.action("achievement")
							break
						end
					end
				end
				achievements = levels
			end)
	)
	scope.add(Net.event("ActivityGain").OnClientEvent:Connect(function(result: Activity)
		local now = os.clock()
		if
			result.amount.m > 0
			and now - lastActivity >= 0.27
			and result.currency ~= "cometShards"
			and result.currency ~= "quasarCores"
		then
			lastActivity = now
			ScreenShake.action(if result.currency == "moonstone" then "mining" else "activity")
		end
	end))
	scope.add(Net.event("EssenceCollected").OnClientEvent:Connect(function()
		local now = os.clock()
		local tier = player:GetAttribute("EssenceTier")
		if typeof(tier) == "number" and tier >= 3 and now - lastPickup >= 0.46 then
			lastPickup = now
			ScreenShake.action("essence")
		end
	end))
	scope.onDestroy(function()
		table.clear(pendingPasses)
	end)
end

return ScreenShakeController
