--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Ambient = require(Shared.Config.Assets).Audio.Ambient
local Signal = require(Shared.Util.Signal)
local Scope = require(script.Parent.Parent.UI.Scope)

local AmbientController = { musicChanged = Signal.new() :: Signal.Signal<boolean> }
local musicEnabled = true
local fade = TweenInfo.new(Ambient.FadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

function AmbientController.isMusicEnabled(): boolean
	return musicEnabled
end

function AmbientController.setMusicEnabled(enabled: boolean)
	if enabled == musicEnabled then
		return
	end
	musicEnabled = enabled
	AmbientController.musicChanged:Fire(enabled)
end

local function makeTrack(name: string, id: string, group: SoundGroup): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = 0
	sound.SoundGroup = group
	sound.Parent = SoundService
	return sound
end

function AmbientController.init() end

function AmbientController.start()
	local scope = Scope.new(script)
	local player = Players.LocalPlayer
	local group = Instance.new("SoundGroup")
	group.Name = "EssenceAmbientMusic"
	group.Volume = if musicEnabled then 1 else 0
	group.Parent = SoundService
	scope.add(AmbientController.musicChanged:Connect(function(enabled: boolean)
		group.Volume = if enabled then 1 else 0
	end))
	local ground = makeTrack("EssenceAmbientGround", Ambient.Ground, group)
	local upper = makeTrack("EssenceAmbientUpper", Ambient.Upper, group)
	local onUpperFloor = false
	local reduced = false

	local function updateMix()
		local current, outgoing =
			if onUpperFloor then upper else ground, if onUpperFloor then ground else upper
		local volume = if onUpperFloor then Ambient.UpperVolume else Ambient.GroundVolume
		if reduced then
			volume *= Ambient.ReducedVolumeScale
		end
		if not current.IsPlaying then
			current:Play()
		end
		TweenService:Create(current, fade, { Volume = volume }):Play()
		if outgoing.IsPlaying then
			TweenService:Create(outgoing, fade, { Volume = 0 }):Play()
		end
	end

	scope.state(function(state)
		local nextReduced = state.data.settings.reducedEffects
		if nextReduced ~= reduced then
			reduced = nextReduced
			updateMix()
		end
	end)

	local worker = task.spawn(function()
		local first = true
		while true do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local isUpper = root.Position.Y >= Ambient.UpperFloorHeight
				if first or isUpper ~= onUpperFloor then
					onUpperFloor = isUpper
					updateMix()
					first = false
				end
			end
			local outgoing = if onUpperFloor then ground else upper
			if outgoing.IsPlaying and outgoing.Volume == 0 then
				outgoing:Stop()
			end
			task.wait(0.25)
		end
	end)
	scope.onDestroy(function()
		task.cancel(worker)
		ground:Destroy()
		upper:Destroy()
		group:Destroy()
	end)
end

return AmbientController
