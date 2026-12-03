--!strict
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
local ComboMeter = require(UI.ComboMeter)
local UpgradeFeedback = require(UI.UpgradeFeedback)
local Announcement = require(UI.Announcement)
local Gui = require(UI.Components.Gui)
local Toast = require(UI.Components.Toast)

type Notification = { text: string, kind: Toast.Kind, color: Color3? }
type Ascension = { ascensions: number, tier: number, shards: Types.BigNum }
type Purchase = { id: string }
type Transcendence = { transcendences: number, aether: Types.BigNum }

local Notify = {}

function Notify.init() end

function Notify.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, root = Gui.screen(playerGui, "EssenceNotifications", 25)
	local scope = Scope.new(screen)
	local rollScreen, rollRoot = Gui.screen(playerGui, "EssenceTitleRoll", 35)
	RollOverlay.mount(rollRoot, Scope.new(rollScreen))
	local stack = Gui.frame(root, "ToastStack", UDim2.fromOffset(308, 286))
	stack.AnchorPoint = Vector2.new(1, 0)
	local scale = Gui.scale(stack)
	local function resize()
		local view = root.AbsoluteSize
		scale.Scale = math.clamp(math.min(view.X / 690, view.Y / 565), 0.50, 1.08)
		local progressScale = math.min(view.X / 610, view.Y / 580, view.X / 575, 1.22)
		local progressRight = view.X / 2 + 274 * progressScale
		local comboScale = ComboMeter.scale(progressScale)
		local comboRight = view.X / 2 + ComboMeter.MAX_WIDTH * comboScale / 2
		local stackLeft = view.X - 12 - 308 * scale.Scale
		local top = if stackLeft < comboRight + 10
			then 28 + 100 * progressScale + ComboMeter.HEIGHT * comboScale
			elseif stackLeft < progressRight + 10 then 18 + 100 * progressScale
			else 18
		stack.Position = UDim2.new(1, -12, 0, top)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()

	local push = Toast.stack(stack)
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
	scope.add(Net.event("Ascended").OnClientEvent:Connect(function(payload: Ascension)
		local tier = Theme.tier(payload.tier)
		Screen.flash(tier.color, 0.68)
		announce(
			"ASCENDED",
			tier.name .. " Essence   •   +" .. BigNum.format(payload.shards) .. " Shards",
			tier.color,
			isReduced()
		)
	end))
	scope.add(Net.event("Transcended").OnClientEvent:Connect(function(payload: Transcendence)
		local color = Theme.currencies.aether.color
		Screen.flash(color, 0.84)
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
			Screen.flash(zone.accent, 0.46)
			announce(string.upper(zone.name), "ZONE UNLOCKED", zone.accent, isReduced())
		end
	end))
	scope.add(Net.event("UpgradeBought").OnClientEvent:Connect(function(payload: Purchase)
		UpgradeFeedback.confirmed:Fire(payload.id, isReduced())
	end))
	Session.start(playerGui)
end

return Notify
