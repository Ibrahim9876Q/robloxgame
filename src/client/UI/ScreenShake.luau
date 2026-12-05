--!strict
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local ShakeAudio = require(Shared.Config.Assets).Audio.Shake
local Presets = require(Shared.Config.ScreenShake)
local Net = require(Shared.Net)
local Signal = require(Shared.Util.Signal)
local Screen = require(Shared.Effects.Screen)
local Scope = require(script.Parent.Scope)
local ShakeMath = require(script.Parent.ScreenShakeMath)
local Theme = require(script.Parent.Theme)

export type Options = { fov: number?, flash: Color3?, duration: number?, cameraScale: number? }

local ScreenShake = { changed = Signal.new() :: Signal.Signal<boolean, number> }
local CAMERA = Enum.RenderPriority.Camera.Value
local PREPARE = "EssenceShakeRestore"
local APPLY = "EssenceShakeApply"
local seed = Random.new():NextNumber(20, 200)
local enabled = Presets.defaultEnabled
local intensity = Presets.defaultIntensity
local reduced = false
local pendingEnabled = 0
local pendingIntensity = 0
local intensityBeforeDrag: number? = nil

local trauma = 0
local cameraScale = 1
local decayPerSecond = 0
local phase = 0
local speed = 20
local fov = 0
local fovAge = 0
local fovDuration = 0
local lastFlash = -math.huge
local impulseReadyAt = 0
local previousImpulse = 0
local runeCardReadyAt = 0
local audioReadyAt = 0
local shakeSound = Instance.new("Sound")
shakeSound.Name = "EssenceScreenShake"
shakeSound.SoundId = ShakeAudio.SoundId
shakeSound.Volume = 0
shakeSound.Parent = SoundService
local bound = false
local writtenCamera: Camera? = nil
local beforeCFrame = CFrame.identity
local writtenCFrame = CFrame.identity
local beforeFov, writtenFov = 0, 0
local moved, changedFov = false, false

local function restore()
	local camera = writtenCamera
	if camera then
		if moved and camera.CFrame == writtenCFrame then
			camera.CFrame = beforeCFrame
		end
		if changedFov and camera.FieldOfView == writtenFov then
			camera.FieldOfView = beforeFov
		end
	end
	writtenCamera = nil
	moved, changedFov = false, false
end

local function stop()
	if bound then
		RunService:UnbindFromRenderStep(PREPARE)
		RunService:UnbindFromRenderStep(APPLY)
		bound = false
	end
	restore()
	trauma, decayPerSecond, fov = 0, 0, 0
	cameraScale = 1
end

local function noise(time: number, channel: number): number
	return math.clamp(math.noise(time, seed, channel) * 2, -1, 1)
end

local function render(delta: number)
	trauma = ShakeMath.decay(trauma, decayPerSecond, delta)
	fovAge += delta
	if fovAge >= fovDuration then
		fov = 0
	end
	if trauma <= 0 and fov == 0 then
		stop()
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	writtenCamera = camera
	local amplitude = ShakeMath.amplitude(trauma, intensity, reduced) * cameraScale
	if amplitude > 0 then
		phase += delta * speed
		beforeCFrame = camera.CFrame
		local rotation = math.rad(3.4) * amplitude
		local distance = 0.32 * amplitude
		camera.CFrame = beforeCFrame
			* CFrame.new(noise(phase, 4) * distance, noise(phase, 11) * distance * 0.72, 0)
			* CFrame.Angles(
				noise(phase, 18) * rotation,
				noise(phase, 26) * rotation * 0.72,
				noise(phase, 38) * rotation * 0.80
			)
		writtenCFrame = camera.CFrame
		moved = true
	end
	if fov ~= 0 then
		beforeFov = camera.FieldOfView
		local punch = fov * ShakeMath.fovEnvelope(fovAge, fovDuration) * intensity
		camera.FieldOfView = math.clamp(beforeFov + punch * (if reduced then 0.5 else 1), 1, 120)
		writtenFov = camera.FieldOfView
		changedFov = true
	end
end

local function addImpulse(impulse: number, opts: Options?, runeCard: boolean)
	if not enabled or intensity <= 0 or impulse ~= impulse or impulse <= 0 then
		return
	end
	local amount = math.clamp(impulse, 0, 1)
	local now = os.clock()
	local boost = if opts then opts.cameraScale or 1 else 1
	local cinematic = boost > 1
	local duration = if opts then opts.duration else nil
	local length = if duration and duration == duration
		then math.clamp(duration, 0.12, if cinematic then 1.95 else 1.15)
		else 0.34
	if runeCard then
		-- Give the card landing room to register during the main batch shake.
		-- Simultaneous rare cards share one tap.
		if now < runeCardReadyAt then
			return
		end
		runeCardReadyAt = now + 0.30
	else
		if not cinematic and now < impulseReadyAt and amount <= previousImpulse then
			return
		end
		impulseReadyAt = now
			+ (if amount >= 0.66 then length * 1.06 elseif amount >= 0.38 then 0.28 else 0.13)
		previousImpulse = amount
	end
	local previous = trauma
	trauma = if runeCard and trauma > amount
		then math.min(1, trauma + 0.22 * amount)
		else ShakeMath.stack(trauma, amount)
	if trauma > previous or cinematic then
		local rate = trauma / length
		if amount >= previous then
			decayPerSecond = rate
			speed = 23 - 12 * amount
			cameraScale = math.clamp(boost, 1, 1.75)
		elseif not runeCard then
			decayPerSecond = math.max(decayPerSecond, rate)
		end
	end
	if not reduced and now >= audioReadyAt and not shakeSound.IsPlaying then
		audioReadyAt = now + ShakeAudio.Cooldown
		shakeSound.Volume = ShakeAudio.MaxVolume
			* math.clamp(amount * intensity * cameraScale, 0, 1)
		shakeSound:Play()
	end
	if opts then
		local punch = opts.fov
		if punch and punch == punch and math.abs(punch) >= math.abs(fov) then
			local limit = if cinematic then 13 else 8
			fov = math.clamp(punch, -limit, limit)
			fovAge = 0
			fovDuration = length * (if fov < 0 then 0.78 else 0.64)
		end
		local color = opts.flash
		if color and now - lastFlash >= 0.6 then
			lastFlash = now
			Screen.flash(color, amount * intensity * 0.37)
		end
	end
	if not bound then
		bound = true
		-- Remove only our last write so cameras that retain their transform never inherit shake.
		RunService:BindToRenderStep(PREPARE, CAMERA - 1, restore)
		RunService:BindToRenderStep(APPLY, CAMERA + 1, render)
	end
end

function ScreenShake.add(impulse: number, opts: Options?)
	addImpulse(impulse, opts, false)
end

function ScreenShake.runeCard()
	local preset = Presets.actions.runeCard
	addImpulse(preset.trauma, { duration = preset.duration }, true)
end

local function applyPreset(preset: Presets.Preset, color: Color3?)
	ScreenShake.add(preset.trauma, {
		duration = preset.duration,
		fov = preset.fov,
		flash = if preset.flash then color or preset.flash else nil,
	})
end

function ScreenShake.action(name: string, color: Color3?)
	local preset = Presets.actions[name]
	if preset then
		applyPreset(preset, color)
	end
end

function ScreenShake.rarity(tier: number, color: Color3?)
	local preset = Presets.rarity[math.clamp(tier, 1, #Presets.rarity)]
	if preset then
		applyPreset(preset, color)
	end
end

function ScreenShake.titleOdds(odds: number, color: Color3)
	if odds >= Theme.titleCinematicOdds then
		local power = Theme.titlePower(odds)
		ScreenShake.add(1, {
			duration = 1.19 + 0.68 * power,
			fov = -8.5 - 4.5 * power,
			cameraScale = 1.12 + 0.63 * power,
		})
		return
	end
	for tier = #Presets.rarity, 1, -1 do
		local preset = Presets.rarity[tier]
		if odds >= preset.minOdds then
			applyPreset(preset, color)
			return
		end
	end
end

function ScreenShake.preferences(): (boolean, number)
	return enabled, math.round(intensity * 100)
end

local function publish()
	if not enabled or intensity == 0 then
		stop()
		shakeSound:Stop()
	end
	ScreenShake.changed:Fire(ScreenShake.preferences())
end

function ScreenShake.setEnabled(value: boolean)
	enabled = value
	pendingEnabled = os.clock() + 2.5
	publish()
	Net.event("SetSetting"):FireServer("screenShake", value)
end

function ScreenShake.previewIntensity(value: number)
	if intensityBeforeDrag == nil then
		intensityBeforeDrag = intensity
	end
	local nextValue = math.clamp(math.round(value), 0, 100) / 100
	if intensity ~= nextValue then
		intensity = nextValue
		publish()
	end
end

function ScreenShake.commitIntensity()
	local before = intensityBeforeDrag
	intensityBeforeDrag = nil
	if before ~= nil and before ~= intensity then
		pendingIntensity = os.clock() + 2.5
		Net.event("SetSetting"):FireServer("screenShakeIntensity", intensity)
	end
end

local scope = Scope.new(script)
scope.state(function(state)
	local settings = state.data.settings
	if settings.reducedEffects and not reduced then
		shakeSound:Stop()
	end
	reduced = settings.reducedEffects
	local replicatedEnabled = settings.screenShake
	local replicatedIntensity = settings.screenShakeIntensity
	local now = os.clock()
	local wasEnabled, wasIntensity = enabled, intensity
	if typeof(replicatedEnabled) == "boolean" then
		if replicatedEnabled == enabled or now >= pendingEnabled then
			enabled = replicatedEnabled
			pendingEnabled = 0
		end
	end
	if
		typeof(replicatedIntensity) == "number"
		and replicatedIntensity >= 0
		and replicatedIntensity <= 1
		and intensityBeforeDrag == nil
		and (replicatedIntensity == intensity or now >= pendingIntensity)
	then
		intensity = replicatedIntensity
		pendingIntensity = 0
	end
	if wasEnabled ~= enabled or wasIntensity ~= intensity then
		publish()
	end
end)
scope.onDestroy(function()
	stop()
	shakeSound:Destroy()
	ScreenShake.changed:DisconnectAll()
end)

return ScreenShake
