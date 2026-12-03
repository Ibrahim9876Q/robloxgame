--!strict
-- Mobile / low-end defaults. On a player's first session, touch-only devices and players with a
-- low saved graphics level start with Reduced Effects on (they can turn it off in Settings).
-- Measured in Studio: Reduced Effects cuts active particle emitters ~106 -> 32, particle rate
-- ~370/s -> 60/s and beams ~190 -> 38 while keeping the look.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local StateController = require(script.Parent:WaitForChild("StateController"))

local FIRST_SESSION_SECONDS = 120 -- only apply the default to brand-new players
local LOW_QUALITY_MAX = 4 -- SavedQualitySetting levels 1-4 count as low-end

local PerformanceController = {}

local PHONE_MAX_SHORT_SIDE = 500 -- pixels; landscape phones are ~340-440 tall

local function isLowEndDevice(): boolean
	if UserInputService.TouchEnabled then
		if not UserInputService.KeyboardEnabled then
			return true
		end
		-- touch screen with a phone-sized viewport (also how Studio's device simulator reports)
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		if math.min(viewport.X, viewport.Y) < PHONE_MAX_SHORT_SIDE then
			return true
		end
	end
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if ok and level ~= Enum.SavedQualitySetting.Automatic then
		return level.Value >= 1 and level.Value <= LOW_QUALITY_MAX
	end
	return false
end

function PerformanceController.init() end

function PerformanceController.start()
	local state = StateController.waitForState()
	if state.data.playTime > FIRST_SESSION_SECONDS then
		return
	end
	if state.data.settings.reducedEffects then
		return
	end
	if isLowEndDevice() then
		Net.event("SetSetting"):FireServer("reducedEffects", true)
	end
end

return PerformanceController
