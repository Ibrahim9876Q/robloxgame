--!strict
-- Phase 9 HUD and ref 16: ~8 px right margin at 1080p. Toasts use a
-- ~308 px column with compact 57 px rows and 9 px gaps (Toast module).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local Screen = require(Shared.Effects.Screen)
local StateController = require(script.Parent.StateController)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Scope = require(UI.Scope)
local Session = require(UI.RollSession)
local RollOverlay = require(UI.RollOverlay)
local TitleReveal = require(UI.TitleReveal)
local PickupNumbers = require(UI.PickupNumbers)
local UpgradeFeedback = require(UI.UpgradeFeedback)
local Announcement = require(UI.Announcement)
local Gui = require(UI.Components.Gui)
local Toast = require(UI.Components.Toast)
local Navigation = require(UI.Navigation)

type TitleAnnouncement = { userId: number, playerName: string, titleId: string, odds: number }
type Notification = {
	text: string,
	kind: Toast.Kind,
	color: Color3?,
	titleAnnouncement: TitleAnnouncement?,
}
type Ascension = { ascensions: number, tier: number, shards: Types.BigNum }
type Purchase = { id: string }
type Transcendence = { transcendences: number, aether: Types.BigNum }
type ActivityGain = { currency: Types.CurrencyId, amount: Types.BigNum, position: Vector3? }

local Notify = {}
local localNotice: ((string, Toast.Kind, Color3?, boolean?) -> ())? = nil

local function postTitleChat(message: string)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local channel = channels
		and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChild("RBXSystem"))
	if channel and channel:IsA("TextChannel") then
		local safeMessage = message:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		channel:DisplaySystemMessage(safeMessage, "TitleRoll")
	end
end

function Notify.showRequirement(text: string)
	if localNotice then
		localNotice(text, "info", nil, Theme.reduced())
	end
end

function Notify.init() end

function Notify.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceNotifications", 25)
	local scope = Scope.new(screen)
	local rollScreen, rollRoot = Gui.screen(playerGui, "EssenceTitleRoll", 35)
	local rollScope = Scope.new(rollScreen)
	RollOverlay.mount(rollRoot, rollScope)
	TitleReveal.mount(playerGui, rollRoot, rollScope)
	local announcementScreen, announcementRoot = Gui.screen(playerGui, "TitleAnnouncements", 110)
	local announcementScope = Scope.new(announcementScreen)
	local stack = Gui.frame(root, "ToastStack", UDim2.fromOffset(0, 0))
	stack.AnchorPoint = Vector2.new(1, 0)
	stack.ClipsDescendants = true
	local menuOpen = false
	local function resize()
		local view = root.AbsoluteSize
		local portrait = view.X < view.Y
		local compact = view.Y < 600
		local inset = playerGui:GetAttribute("LeaderboardInset")
		local beside = not portrait and typeof(inset) == "number" and inset or 0
		local width = math.round(
			math.min(
				if compact then 216 else 336,
				view.X * (if portrait then 0.63 elseif compact and menuOpen then 0.13 else 0.28)
			)
		)
		stack.Size = UDim2.fromOffset(width, if compact then 144 else 228)
		local top = if portrait
			then 140
			elseif compact and beside > 0 then 63
			elseif compact then 44
			else 55
		stack.Position = UDim2.new(1, -beside - 9, 0, top)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	scope.add(playerGui:GetAttributeChangedSignal("LeaderboardInset"):Connect(resize))
	scope.add(Navigation.changed:Connect(function(page)
		menuOpen = page ~= nil
		resize()
	end))
	resize()

	local push = Toast.stack(stack)
	localNotice = push
	scope.onDestroy(function()
		localNotice = nil
	end)
	local announce = Announcement.new(root)
	local announceTitle = Announcement.new(announcementRoot, "title")
	local pickedUp = PickupNumbers.new(playerGui, player, scope)
	local function isReduced(): boolean
		local state = StateController.get()
		return state ~= nil and state.data.settings.reducedEffects
	end

	local function showTitle(playerName: string, title: Types.TitleDef)
		local odds = Theme.titleOdds(title.chance)
		announceTitle(
			title.name,
			playerName .. " rolled it   •   " .. odds,
			title.secondary,
			isReduced()
		)
		postTitleChat(("%s rolled %s (%s)!"):format(playerName, title.name, odds))
	end

	local coalesced: { Session.Result } = {}
	announcementScope.add(Session.coalesced:Connect(function(result)
		table.insert(coalesced, result)
	end))
	announcementScope.add(Session.revealed:Connect(function(result)
		for _, missed in coalesced do
			local def = Theme.titles[missed.titleId]
			local odds = Theme.titleOdds(def.chance)
			postTitleChat(("%s rolled %s (%s)!"):format(player.DisplayName, def.name, odds))
		end
		table.clear(coalesced)
		local def = Theme.titles[result.titleId]
		if def and def.chance >= Theme.titleAnnouncementOdds then
			-- The personal server result is presented at the reel's reveal.
			showTitle(player.DisplayName, def)
		end
	end))
	scope.add(Net.event("Notify").OnClientEvent:Connect(function(payload: Notification)
		local title = payload.titleAnnouncement
		if title then
			local def = Theme.titles[title.titleId]
			if def and title.odds == def.chance and title.userId ~= player.UserId then
				showTitle(title.playerName, def)
			end
			return
		end
		push(payload.text, payload.kind, payload.color, isReduced())
	end))
	scope.add(
		Net.event("EssenceCollected").OnClientEvent
			:Connect(function(_ids: { number }, gain: Types.BigNum)
				pickedUp(gain)
			end)
	)
	scope.add(Net.event("ActivityGain").OnClientEvent:Connect(function(payload: ActivityGain)
		pickedUp(payload.amount, payload.currency, payload.position)
	end))
	scope.add(Net.event("Ascended").OnClientEvent:Connect(function(payload: Ascension)
		local tier = Theme.tier(payload.tier)
		announce(
			"ASCENDED",
			tier.name .. " Essence   •   +" .. BigNum.format(payload.shards) .. " Shards",
			tier.color,
			isReduced()
		)
	end))
	scope.add(Net.event("Rebirthed").OnClientEvent:Connect(function(payload: Types.RebirthResult)
		announce(
			"REBORN",
			`x{BigNum.format(payload.multiplier)} Essence until Ascension`,
			Config.Rebirth.accent,
			isReduced()
		)
	end))
	scope.add(Net.event("Transcended").OnClientEvent:Connect(function(payload: Transcendence)
		local color = Theme.currencies.aether.color
		announce(
			"TRANSCENDED",
			"+" .. BigNum.format(payload.aether) .. " Aether",
			color,
			isReduced()
		)
	end))
	scope.add(Net.event("ZoneUnlocked").OnClientEvent:Connect(function(id: string)
		local zone = Theme.zones[id]
		if zone then
			if not isReduced() then
				Screen.flash(zone.accent, 0.46)
			end
			announce(string.upper(zone.name), "ZONE UNLOCKED", zone.accent, isReduced())
		end
	end))
	scope.add(Net.event("UpgradeBought").OnClientEvent:Connect(function(payload: Purchase)
		UpgradeFeedback.confirmed:Fire(payload.id, isReduced())
	end))
	Session.start(playerGui)
end

return Notify
