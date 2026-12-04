--!strict
-- robloxgame server entry point. Two-phase bootstrap: init() all systems,
-- then start() all systems (see roblox-dev architecture guidance).

local Systems = script:FindFirstChild("Systems")

local loaded: { [string]: any } = {}
if Systems then
	for _, child in Systems:GetChildren() do
		if child:IsA("ModuleScript") then
			loaded[child.Name] = require(child) :: any
		end
	end
end

for _, system in loaded do
	if typeof(system.init) == "function" then
		system.init()
	end
end

-- World-dependent systems see the finished map on their very first lookup.
local worldBuilder = assert(loaded.WorldBuilder, "Missing WorldBuilder system")
worldBuilder.start()

for name, system in loaded do
	if name ~= "WorldBuilder" and typeof(system.start) == "function" then
		task.spawn(system.start)
	end
end
worldBuilder.startSpawning()

print("[robloxgame] server started")
