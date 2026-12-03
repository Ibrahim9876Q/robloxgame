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
	local stack = Gui.frame(root, "ToastStack", UDim2.fromScale(308 / 1920, 286 / 1080))
	stack.AnchorPoint = Vector2.new(1, 0)
	Gui.aspect(stack, 308 / 286)
	local function resize()
		local view = root.AbsoluteSize
		local width = if view.X < view.Y then 0.65 elseif view.Y < 600 then 0.26 else 308 / 1920
		stack.Size = UDim2.fromScale(width, if view.Y < 600 then 0.46 else 286 / 1080)
		stack.Position = UDim2.fromScale(0.994, if view.X < view.Y then 0.13 else 0.04)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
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
		if not isReduced() then
			Screen.flash(tier.color, 0.68)
		end
		announce(
			"ASCENDED",
			tier.name .. " Essence   •   +" .. BigNum.format(payload.shards) .. " Shards",
			tier.color,
			isReduced()
		)
	end))
	scope.add(Net.event("Transcended").OnClientEvent:Connect(function(payload: Transcendence)
		local color = Theme.currencies.aether.color
		if not isReduced() then
			Screen.flash(color, 0.84)
		end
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
