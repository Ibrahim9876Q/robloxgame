--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local StateController = require(script.Parent.StateController)

local AtmosphereController = {}
local TRANSITION = TweenInfo.new(1.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local floorTints = {
	Color3.fromRGB(244, 244, 255),
	Color3.fromRGB(255, 248, 237),
	Color3.fromRGB(238, 245, 255),
}
local upperLighting = {
	[2] = {
		Ambient = Color3.fromRGB(119, 111, 108),
		OutdoorAmbient = Color3.fromRGB(158, 145, 134),
		ExposureCompensation = 0.28,
	},
	[3] = {
		Ambient = Color3.fromRGB(108, 118, 145),
		OutdoorAmbient = Color3.fromRGB(139, 153, 180),
		ExposureCompensation = 0.27,
	},
}

function AtmosphereController.init() end

function AtmosphereController.start()
	local world = Workspace:WaitForChild("World", 20)
	local sky = world and world:WaitForChild("Atmosphere", 15)
	if not world or not sky then
		return
	end

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Floor Tint"
	grade.TintColor = floorTints[1]
	grade.Parent = Lighting

	local spawnLighting = {
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		ExposureCompensation = Lighting.ExposureCompensation,
	}
	local beams: { Beam } = {}
	local emitters: { ParticleEmitter } = {}
	for _, instance in sky:GetDescendants() do
		if instance:IsA("Beam") then
			table.insert(beams, instance)
		elseif instance:IsA("ParticleEmitter") then
			table.insert(emitters, instance)
		end
	end

	local reduced = false
	local currentFloor = 1
	local tintTween: Tween? = nil
	local lightingTween: Tween? = nil
	local function cancelTransition()
		if tintTween then
			tintTween:Destroy()
			tintTween = nil
		end
		if lightingTween then
			lightingTween:Destroy()
			lightingTween = nil
		end
	end
	local player = Players.LocalPlayer
	local function syncSettings()
		local state = StateController.get()
		reduced = state ~= nil and state.data.settings.reducedEffects
		for _, beam in beams do
			beam.Enabled = not reduced or beam:GetAttribute("Layer") == 1
		end
		for _, emitter in emitters do
			if reduced then
				emitter.Enabled = false
				emitter:Clear()
			end
		end
	end
	local settings = StateController.changed:Connect(syncSettings)
	syncSettings()

	local watcher = task.spawn(function()
		while world.Parent do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local height = root.Position.Y
				local floor = if height < 110 then 1 elseif height < 330 then 2 else 3
				if floor ~= currentFloor then
					currentFloor = floor
					cancelTransition()
					local nextTint =
						TweenService:Create(grade, TRANSITION, { TintColor = floorTints[floor] })
					local nextLighting = TweenService:Create(
						Lighting,
						TRANSITION,
						upperLighting[floor] or spawnLighting
					)
					tintTween = nextTint
					lightingTween = nextLighting
					nextTint:Play()
					nextLighting:Play()
				end
				for _, emitter in emitters do
					local carrier = emitter.Parent
					if carrier and carrier:IsA("BasePart") then
						local near = (carrier.Position - root.Position).Magnitude < 136
						local enabled = not reduced and near
						if emitter.Enabled ~= enabled then
							emitter.Enabled = enabled
							if not enabled then
								emitter:Clear()
							end
						end
					end
				end
			end
			task.wait(0.3)
		end
	end)
	local worldConnection: RBXScriptConnection? = nil
	local scriptConnection: RBXScriptConnection? = nil
	local function cleanup()
		if worldConnection then
			worldConnection:Disconnect()
		end
		if scriptConnection then
			scriptConnection:Disconnect()
		end
		settings:Disconnect()
		if coroutine.status(watcher) ~= "dead" then
			task.cancel(watcher)
		end
		cancelTransition()
		Lighting.Ambient = spawnLighting.Ambient
		Lighting.OutdoorAmbient = spawnLighting.OutdoorAmbient
		Lighting.ExposureCompensation = spawnLighting.ExposureCompensation
		grade:Destroy()
	end
	worldConnection = world.Destroying:Connect(cleanup)
	scriptConnection = script.Destroying:Connect(cleanup)
end

return AtmosphereController
