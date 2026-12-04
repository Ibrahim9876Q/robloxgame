--!strict
-- robloxgame client entry point. Two-phase bootstrap: init() all controllers,
-- then start() all controllers.

local Workspace = game:GetService("Workspace")

-- Mesh warmups and activity controllers start after the server finishes the
-- map, including in solo Play where both contexts use the same mesh budget.
local world = Workspace:FindFirstChild("World")
while not world do
	Workspace.ChildAdded:Wait()
	world = Workspace:FindFirstChild("World")
end
while world:GetAttribute("GroundReady") ~= true do
	world:GetAttributeChangedSignal("GroundReady"):Wait()
end

local Controllers = script:FindFirstChild("Controllers")

local loaded: { [string]: any } = {}
if Controllers then
	for _, child in Controllers:GetChildren() do
		if child:IsA("ModuleScript") then
			loaded[child.Name] = require(child) :: any
		end
	end
end

for _, controller in loaded do
	if typeof(controller.init) == "function" then
		controller.init()
	end
end

for _, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(controller.start)
	end
end

print("[robloxgame] client started")
