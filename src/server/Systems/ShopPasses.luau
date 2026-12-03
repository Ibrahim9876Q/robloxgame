--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Shop = require(Shared.Config.Shop)
local Stats = require(Shared.Stats)
local StateService = require(script.Parent.StateService)

type Session = {
	owned: { [string]: boolean },
	revision: number,
	refreshAt: number,
	refreshing: boolean,
}

local ShopPasses = {}
local sessions: { [Player]: Session } = {}
local byId: { [number]: Shop.Pass } = {}
for _, pass in Shop.Passes do
	if pass.id then
		byId[pass.id] = pass
	end
end

local function apply(player: Player, session: Session)
	local data = StateService.get(player)
	if not data then
		return
	end
	local owned = session.owned
	for _, pass in Shop.Passes do
		player:SetAttribute("ShopPass_" .. pass.key, owned[pass.key] == true)
	end
	StateService.mutate(player, function(profile)
		Stats.setOwnedPasses(profile, owned)
	end)
	local clones, slots, title, chatTag = Stats.shopPerks(data)
	player:SetAttribute("RuneCloneBonus", clones)
	player:SetAttribute("TitleSlotCount", slots)
	player:SetAttribute("VIPTitle", title)
	player:SetAttribute("VIPChatTag", chatTag)
end

local function refresh(player: Player, session: Session)
	local revision = session.revision
	local nextOwned = table.clone(session.owned)
	local changed = false
	local failed = false
	local offlineMultiplier: number? = nil
	for id, def in byId do
		local ok, owns =
			pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
		if sessions[player] ~= session or player.Parent ~= Players then
			return
		end
		if session.revision ~= revision then
			session.refreshing = false
			session.refreshAt = os.clock() + Shop.PASS_RETRY_INTERVAL
			return
		end
		if ok then
			if owns ~= (nextOwned[def.key] == true) then
				nextOwned[def.key] = owns
				changed = true
			end
			local perk = def.perk
			if def.key == Shop.EssencePass.key and perk then
				offlineMultiplier = if owns then perk.amount else 1
			end
		else
			failed = true
		end
	end
	session.refreshing = false
	session.refreshAt = os.clock()
		+ (if failed then Shop.PASS_RETRY_INTERVAL else Shop.PASS_REFRESH_INTERVAL)
	if changed then
		session.owned = nextOwned
		apply(player, session)
	end
	if offlineMultiplier then
		StateService.resolveOfflineEssence(player, offlineMultiplier)
	end
end

function ShopPasses.attach(player: Player)
	local session: Session = { owned = {}, revision = 0, refreshAt = 0, refreshing = false }
	sessions[player] = session
	apply(player, session)
end

function ShopPasses.remove(player: Player)
	sessions[player] = nil
end

function ShopPasses.owns(player: Player, key: string): boolean
	local session = sessions[player]
	return session ~= nil and session.owned[key] == true
end

function ShopPasses.tick(now: number)
	if not next(byId) then
		return
	end
	for player, session in sessions do
		if not session.refreshing and now >= session.refreshAt then
			session.refreshing = true
			task.spawn(refresh, player, session)
		end
	end
end

function ShopPasses.purchaseFinished(player: Player, id: number, purchased: boolean)
	local def = byId[id]
	local session = sessions[player]
	if not purchased or not def or not session or player.Parent ~= Players then
		return
	end
	-- The server-side completion signal's result comes from Roblox. Invalidate
	-- any earlier ownership query to keep a stale result from undoing the grant.
	session.revision += 1
	if def.key == Shop.EssencePass.key and not session.owned[def.key] then
		StateService.resolveOfflineEssence(player, 1)
	end
	session.owned[def.key] = true
	apply(player, session)
end

return ShopPasses
