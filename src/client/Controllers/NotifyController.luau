--!strict
-- Phase 9 HUD and ref 16: ~8 px right margin at 1080p. Toasts use a
-- ~308 px column with compact 57 px rows and 9 px gaps (Toast module).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local Screen = require(Shared.Effects.Screen)
local StateController = require(script.Parent.StateController)

local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local Scope = require(UI.Scope)
local Session = require(UI.RollSession)
local RollOverlay = require(UI.RollOverlay)
local PickupNumbers = require(UI.PickupNumbers)
local UpgradeFeedback = require(UI.UpgradeFeedback)
local Announcement = require(UI.Announcement)
local Gui = require(UI.Components.Gui)
local Toast = require(UI.Components.Toast)
local Navigation = require(UI.Navigation)

type Notification = { text: string, kind: Toast.Kind, color: Color3? }
type Ascension = { ascensions: number, tier: number, shards: Types.BigNum }
type Purchase = { id: string }
type Transcendence = { transcendences: number, aether: Types.BigNum }
type ActivityGain = { currency: Types.CurrencyId, amount: Types.BigNum, position: Vector3? }

local Notify = {}
local localNotice: ((string, Toast.Kind, Color3?, boolean?) -> ())? = nil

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
	RollOverlay.mount(rollRoot, Scope.new(rollScreen))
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
	local pickedUp = PickupNumbers.new(playerGui, player, scope)
	local function isReduced(): boolean
		local state = StateController.get()
		return state ~= nil and state.data.settings.reducedEffects
	end

	scope.add(Net.event("Notify").OnClientEvent:Connect(function(payload: Notification)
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
