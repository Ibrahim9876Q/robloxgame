--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Types = require(ReplicatedStorage.Shared.Types)

type Connection = RBXScriptConnection | Signal.Connection

export type Scope = {
	add: (connection: Connection) -> (),
	onDestroy: (callback: () -> ()) -> (),
	state: (callback: (Types.ClientState) -> ()) -> (),
}

local Scope = {}

local function disconnect(connection: Connection)
	if typeof(connection) == "RBXScriptConnection" then
		connection:Disconnect()
		return
	end
	connection:Disconnect()
end

function Scope.new(owner: Instance): Scope
	local connections: { Connection } = {}
	local callbacks: { () -> () } = {}
	local alive = true
	local scope = {} :: Scope

	function scope.add(connection: Connection)
		if alive then
			table.insert(connections, connection)
		else
			disconnect(connection)
		end
	end

	function scope.onDestroy(callback: () -> ())
		if alive then
			table.insert(callbacks, callback)
		else
			callback()
		end
	end

	function scope.state(callback: (Types.ClientState) -> ())
		scope.add(StateController.changed:Connect(function(state)
			if alive and owner.Parent and StateController.get() == state then
				callback(state)
			end
		end))
		local state = StateController.get()
		if alive and state then
			callback(state)
		end
	end

	scope.add(owner.Destroying:Connect(function()
		alive = false
		for _, connection in connections do
			disconnect(connection)
		end
		for _, callback in callbacks do
			callback()
		end
		table.clear(connections)
		table.clear(callbacks)
	end))
	return scope
end

return Scope
