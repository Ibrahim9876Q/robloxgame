--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Shop = require(Shared.Config.Shop)
local Stats = require(Shared.Stats)
local StateService = require(script.Parent.StateService)

type Session = {
	owned: { [string]: boolean },
	checked: { [string]: boolean },
	prompting: { [string]: number },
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

local function ready(session: Session, pass: Shop.Pass): boolean
	return not pass.id or (session.checked[pass.key] == true and session.prompting[pass.key] == nil)
end

local function mirrorReadiness(player: Player, session: Session, pass: Shop.Pass)
	player:SetAttribute("ShopPassReady_" .. pass.key, ready(session, pass))
end

local function apply(player: Player, session: Session)
	local data = StateService.get(player)
	if not data then
		return
	end
	local owned = Shop.savedPerks(data.counters)
	for key, hasPass in session.owned do
		if hasPass then
			owned[key] = true
		end
	end
	for _, pass in Shop.Passes do
		player:SetAttribute("ShopPass_" .. pass.key, owned[pass.key] == true)
		mirrorReadiness(player, session, pass)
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
	local nextChecked = table.clone(session.checked)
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
			nextChecked[def.key] = true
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
	session.checked = nextChecked
	if changed then
		session.owned = nextOwned
		apply(player, session)
	else
		for _, pass in byId do
			mirrorReadiness(player, session, pass)
		end
	end
	if offlineMultiplier then
		StateService.resolveOfflineEssence(player, offlineMultiplier)
	end
end

function ShopPasses.attach(player: Player)
	local session: Session = {
		owned = {},
		checked = {},
		prompting = {},
		revision = 0,
		refreshAt = 0,
		refreshing = false,
	}
	sessions[player] = session
	apply(player, session)
end

function ShopPasses.remove(player: Player)
	sessions[player] = nil
end

function ShopPasses.owns(player: Player, key: string): boolean
	local session = sessions[player]
	local data = StateService.get(player)
	return (session ~= nil and session.owned[key] == true)
		or (data ~= nil and data.counters[Shop.perkCounter(key)] == 1)
end

function ShopPasses.ready(player: Player, pass: Shop.Pass): boolean
	local session = sessions[player]
	return not pass.id or (session ~= nil and ready(session, pass))
end

function ShopPasses.beginPrompt(player: Player, pass: Shop.Pass): boolean
	local session = sessions[player]
	if not session or session.prompting[pass.key] then
		return false
	end
	session.prompting[pass.key] = os.clock() + Shop.PASS_PROMPT_TIMEOUT
	mirrorReadiness(player, session, pass)
	return true
end

function ShopPasses.cancelPrompt(player: Player, pass: Shop.Pass)
	local session = sessions[player]
	if session then
		session.prompting[pass.key] = nil
		mirrorReadiness(player, session, pass)
	end
end

function ShopPasses.sync(player: Player)
	local session = sessions[player]
	if session then
		apply(player, session)
	end
end

function ShopPasses.tick(now: number)
	if not next(byId) then
		return
	end
	for player, session in sessions do
		for _, pass in byId do
			local deadline = session.prompting[pass.key]
			if deadline and now >= deadline then
				ShopPasses.cancelPrompt(player, pass)
			end
		end
		if not session.refreshing and now >= session.refreshAt then
			session.refreshing = true
			task.spawn(refresh, player, session)
		end
	end
end

function ShopPasses.purchaseFinished(player: Player, id: number, purchased: boolean)
	local def = byId[id]
	local session = sessions[player]
	if not def or not session or player.Parent ~= Players then
		return
	end
	ShopPasses.cancelPrompt(player, def)
	if not purchased then
		return
	end
	-- The server-side completion signal's result comes from Roblox. Invalidate
	-- any earlier ownership query to keep a stale result from undoing the grant.
	session.revision += 1
	if def.key == Shop.EssencePass.key and not session.owned[def.key] then
		StateService.resolveOfflineEssence(player, 1)
	end
	session.owned[def.key] = true
	session.checked[def.key] = true
	apply(player, session)
end

return ShopPasses
