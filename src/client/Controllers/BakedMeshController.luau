--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hydrator = require(script.Parent.Parent.Mesh.Hydrator)
local PrimitiveWarnings = require(script.Parent.Parent.Mesh.PrimitiveWarnings)

local BakedMeshController = {}

function BakedMeshController.start()
	local world = Workspace:FindFirstChild("World")
	if not world then
		return
	end
	local mode = if RunService:IsStudio()
		then Workspace:GetAttribute("ProfileBakedHydration")
		else nil
	local mobile = if mode == "phone"
		then true
		elseif mode == "desktop" then false
		else UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local update, stop, snapshot = Hydrator.watch(world, mobile)
	if mode == "phone" or mode == "desktop" then
		local HydrationProfile = require(script.Parent.Parent.Mesh.HydrationProfile)
		update = HydrationProfile.wrap(mode, update, snapshot)
	end
	local audit = PrimitiveWarnings.watch(world)
	local player = Players.LocalPlayer
	local lastPosition: Vector3? = nil
	while script.Parent and world.Parent == Workspace do
		local character = player.Character
		local root = character and character.PrimaryPart
		if root then
			lastPosition = root.Position
		end
		update(lastPosition)
		audit()
		task.wait(0.25)
	end
	stop()
end

return BakedMeshController
