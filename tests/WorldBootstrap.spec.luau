--!strict

local fs = require("@lune/fs")

local function execute(path, rootName, modules, environment)
	local children = {}
	for name in modules do
		table.insert(children, {
			Name = name,
			IsA = function()
				return true
			end,
		})
	end
	environment.script = {
		FindFirstChild = function(_, name)
			assert(name == rootName)
			return {
				GetChildren = function()
					return children
				end,
			}
		end,
	}
	environment.require = function(module)
		if environment.onRequire then
			environment.onRequire()
		end
		return modules[module.Name]
	end
	environment.task = {
		spawn = function(start)
			start()
		end,
	}
	local run = assert(loadstring(fs.readFile(path), "=" .. path))
	setfenv(run, setmetatable(environment, { __index = getfenv() }))
	run()
end

local serverPhase = 0
execute("src/server/init.server.luau", "Systems", {
	WorldBuilder = {
		start = function()
			assert(serverPhase == 1)
			serverPhase = 2
		end,
		startSpawning = function()
			assert(serverPhase == 3)
			serverPhase = 4
		end,
	},
	Activity = {
		init = function()
			serverPhase = 1
		end,
		start = function()
			assert(serverPhase == 2)
			serverPhase = 3
		end,
	},
}, {})
assert(serverPhase == 4)

local published, ready, started = false, false, false
local world = {
	GetAttribute = function(_, name)
		assert(name == "GroundReady")
		return ready
	end,
	GetAttributeChangedSignal = function(_, name)
		assert(name == "GroundReady")
		return {
			Wait = function()
				ready = true
			end,
		}
	end,
}
local workspace = {
	FindFirstChild = function(_, name)
		assert(name == "World")
		return if published then world else nil
	end,
	ChildAdded = {
		Wait = function()
			published = true
		end,
	},
}
execute("src/client/init.client.luau", "Controllers", {
	Effects = {
		start = function()
			started = published and ready
		end,
	},
}, {
	game = {
		GetService = function(_, name)
			assert(name == "Workspace")
			return workspace
		end,
	},
	onRequire = function()
		assert(ready, "Client allocated content during server construction")
	end,
})
assert(started)
print(
	"World bootstrap: geometry before systems, spawning after systems, and client readiness passed"
)
