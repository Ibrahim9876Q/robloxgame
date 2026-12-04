--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Effects = ReplicatedStorage.Shared.Effects
local Atmosphere = Effects.Atmosphere
local Islands = require(Atmosphere.Islands)
local Life = require(Atmosphere.IslandLife)
local Meshes = require(Atmosphere.Meshes)
local Motion = require(Effects.Motion)
local NearAir = require(Atmosphere.NearAir)
local Palette = require(Atmosphere.Palette)
local Particles = require(Atmosphere.Particles)
local Sky = require(Atmosphere.Sky)
local Spatial = require(Atmosphere.Spatial)
local StateController = require(script.Parent.StateController)

local AtmosphereController = {}
local TRANSITION = TweenInfo.new(1.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local CAMERA_MAX_ZOOM = 145
type IslandScene = { island: Islands.Island, scene: Life.Scene? }

local function animate(world: Instance, epoch: number): () -> ()
	local layer = Instance.new("Folder")
	layer.Name = "LocalAtmosphere"
	layer.Parent = world

	local state = StateController.get()
	local reduced = state ~= nil and state.data.settings.reducedEffects
	local sky = Sky.build(layer)
	local initialCamera = Workspace.CurrentCamera
	if initialCamera then
		Sky.step(sky, os.clock() - epoch, initialCamera.CFrame.Position, reduced)
	end
	local nearAir = NearAir.build(layer)
	local updateParticles, closeParticles = Particles.track(world)
	local player = Players.LocalPlayer
	local currentIsland: Islands.Island? = nil
	local currentFloor: number? = nil
	local grade: ColorCorrectionEffect?
	local gradeTween: Tween?
	local fillTween: Tween?
	local islands: { Islands.Island } = {}
	local scenes: { [string]: IslandScene } = {}
	local playing: { [string]: Life.Scene } = {}
	local closed = false

	local function cancelTweens()
		if gradeTween then
			gradeTween:Cancel()
			gradeTween:Destroy()
			gradeTween = nil
		end
		if fillTween then
			fillTween:Cancel()
			fillTween:Destroy()
			fillTween = nil
		end
	end

	local function mood(position: Vector3?, floor: number)
		if not position then
			return
		end
		local island = Islands.at(islands, position, currentIsland)
		local foundGrade = Lighting:FindFirstChild(Palette.gradeName)
		if not foundGrade or not foundGrade:IsA("ColorCorrectionEffect") then
			return
		end
		if island == currentIsland and floor == currentFloor and grade == foundGrade then
			return
		end
		currentIsland, currentFloor = island, floor
		grade = foundGrade
		local fill = Palette.fill[floor]
		local tint = if island
			then Palette.mood(island.accent)
			elseif floor > 1 then Palette.mood(Palette.floorAccents[floor])
			else Palette.tint
		cancelTweens()
		local nextGrade = TweenService:Create(foundGrade, TRANSITION, {
			TintColor = tint,
			Brightness = fill.brightness,
			Contrast = fill.contrast,
			Saturation = fill.saturation,
		})
		local nextFill = TweenService:Create(Lighting, TRANSITION, {
			Ambient = fill.ambient,
			OutdoorAmbient = fill.outdoor,
			ExposureCompensation = fill.exposure,
		})
		gradeTween, fillTween = nextGrade, nextFill
		nextGrade:Play()
		nextFill:Play()
	end

	local function drop(id: string, record: IslandScene)
		if record.scene then
			Life.destroy(record.scene)
			record.scene = nil
		end
		playing[id] = nil
	end

	local function layoutChanged(updated: { Islands.Island })
		for index, island in updated do
			local record = scenes[island.id]
			if record and Islands.same(island, record.island) then
				updated[index] = record.island
			else
				if record then
					drop(island.id, record)
				end
				scenes[island.id] = { island = island }
			end
		end
		for id, record in scenes do
			if not table.find(updated, record.island) then
				drop(id, record)
				scenes[id] = nil
			end
		end
		islands = updated
	end

	local unwatchLayout = Islands.watch(world, layoutChanged)
	local nextScan = 0

	local function refresh()
		if closed or world.Parent ~= Workspace then
			return
		end
		local character = player.Character
		local root = character and character.PrimaryPart
		local playerPosition = if root then root.Position else nil
		local floor = if playerPosition then Motion.floor(playerPosition.Y) else 1
		mood(playerPosition, floor)
		local camera = Workspace.CurrentCamera
		local position = if camera then camera.CFrame.Position else nil
		if position then
			for id, record in scenes do
				local island = record.island
				local delta = position - island.center
				local distance = if record.scene then 270 else 250
				if Spatial.nearIsland(delta.X, delta.Y, delta.Z, island.radius, distance) then
					if not record.scene then
						local scene = Life.build(layer, island)
						record.scene, playing[id] = scene, scene
						Life.step(scene, os.clock() - epoch, position, reduced)
					end
				elseif record.scene then
					drop(id, record)
				end
			end
		end
		NearAir.refresh(
			nearAir,
			world:FindFirstChild("Geometry"),
			playerPosition,
			position,
			floor,
			islands,
			currentIsland,
			reduced
		)
		updateParticles(position, reduced)
	end

	local settings = StateController.changed:Connect(function(snapshot)
		local nextSetting = snapshot.data.settings.reducedEffects
		if reduced ~= nextSetting then
			reduced = nextSetting
			refresh()
		end
	end)

	Motion.watch(script, 30, function(time)
		if world.Parent ~= Workspace then
			return
		end
		if time >= nextScan then
			nextScan = time + 0.2
			task.defer(refresh)
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local position = camera.CFrame.Position
			local age = time - epoch
			debug.profilebegin("Phase11Atmosphere")
			Sky.step(sky, age, position, reduced)
			NearAir.step(nearAir, age, position, reduced)
			for _, scene in playing do
				Life.step(scene, age, position, reduced)
			end
			debug.profileend()
		end
	end)

	return function()
		closed = true
		Motion.unwatch(script)
		settings:Disconnect()
		unwatchLayout()
		closeParticles()
		NearAir.destroy(nearAir)
		cancelTweens()
		local fill = Palette.fill[1]
		Lighting.Ambient, Lighting.OutdoorAmbient = fill.ambient, fill.outdoor
		Lighting.ExposureCompensation = fill.exposure
		if grade then
			grade.TintColor = Palette.tint
			grade.Brightness, grade.Contrast = fill.brightness, fill.contrast
			grade.Saturation = fill.saturation
		end
		for id, record in scenes do
			drop(id, record)
		end
		layer:Destroy()
	end
end

function AtmosphereController.init()
	Players.LocalPlayer.CameraMaxZoomDistance = CAMERA_MAX_ZOOM
end

function AtmosphereController.start()
	local epoch = os.clock()
	local current: Instance?
	local close: (() -> ())?
	local function bind(world: Instance?, upgraded: boolean?)
		if world == current and not upgraded then
			return
		end
		if close then
			close()
			close = nil
		end
		current = world
		if world then
			close = animate(world, epoch)
		end
	end

	local added = Workspace.ChildAdded:Connect(function(child)
		if child.Name == "World" then
			bind(child)
		end
	end)
	local removing = Workspace.ChildRemoved:Connect(function(child)
		if child == current then
			bind(Workspace:FindFirstChild("World"))
		end
	end)
	script.Destroying:Once(function()
		added:Disconnect()
		removing:Disconnect()
		bind(nil)
	end)
	bind(Workspace:FindFirstChild("World"))
	task.defer(function()
		-- The backdrop and ambient effects are visible while cold templates wait in the queue.
		if Meshes.prepare() and current and current.Parent == Workspace then
			bind(current, true)
		end
	end)
end

return AtmosphereController
