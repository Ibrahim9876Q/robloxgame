--!strict

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hydrator = require(script.Parent.Parent.Mesh.Hydrator)

local BakedMeshController = {}

function BakedMeshController.start()
	local world = Workspace:FindFirstChild("World")
	if not world then
		return
	end
	local update, stop = Hydrator.watch(
		world,
		UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	)
	local player = Players.LocalPlayer
	local lastPosition: Vector3? = nil
	while script.Parent and world.Parent == Workspace do
		local character = player.Character
		local root = character and character.PrimaryPart
		if root then
			lastPosition = root.Position
		end
		update(lastPosition)
		task.wait(0.25)
	end
	stop()
end

return BakedMeshController
