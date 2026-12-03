--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Space = require(Shared.Effects.Space)
local Types = require(Shared.Types)

local CHECK_INTERVAL = 0.1
local ActivityController = {}

function ActivityController.init() end

function ActivityController.start()
	local state = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)
	local world = Workspace:WaitForChild("World")
	local player = Players.LocalPlayer
	local active: Model? = nil
	local voidColor = Color3.fromRGB(174, 118, 255)
	for _, currency in Config.Currencies do
		if currency.id == "voidMatter" then
			voidColor = currency.color
			break
		end
	end

	local function setSolar(model: Model?)
		if active == model then
			return
		end
		if active then
			Space.solarCharge(active, false)
		end
		active = model
		if model then
			Space.solarCharge(model, true)
		end
	end

	local earned = Net.event("ActivityGain").OnClientEvent
		:Connect(function(payload: { currency: Types.CurrencyId, position: Vector3? })
			if payload.currency ~= "voidMatter" then
				return
			end
			local void = world:FindFirstChild("Void")
			local anchor = void and void:FindFirstChild("Singularity")
			local root = character.getRoot(player.Character)
			local from = payload.position or (root and root.Position)
			if from and anchor and anchor:IsA("BasePart") then
				Space.voidFeed(from, anchor.Position, voidColor)
			end
		end)
	local removing = player.CharacterRemoving:Connect(function(model)
		if active == model then
			setSolar(nil)
		end
	end)

	local elapsed = CHECK_INTERVAL
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK_INTERVAL then
			return
		end
		elapsed %= CHECK_INTERVAL
		local snapshot = state.get()
		if not snapshot or not snapshot.data.zones.solar_array then
			setSolar(nil)
			return
		end
		local pads = world:FindFirstChild("Pads")
		local focus = pads and pads:FindFirstChild("SolarFocus")
		local model = player.Character
		local root = character.getRoot(model)
		local charging = root
			and focus
			and focus:IsA("BasePart")
			and character.isStandingOnPad(root, focus)
		setSolar(if charging then model else nil)
	end)

	script.Destroying:Once(function()
		earned:Disconnect()
		removing:Disconnect()
		heartbeat:Disconnect()
		setSolar(nil)
	end)
end

return ActivityController
