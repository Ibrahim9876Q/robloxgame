--!strict
-- Client-side mirror of this player's state. The server pushes a full ClientState on the
-- "StateSnapshot" remote whenever it changes (throttled). Read it with StateController.get(),
-- react with StateController.changed:Connect(fn(state)). Never treat it as authoritative.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))
local Types = require(Shared:WaitForChild("Types"))

local StateController = {}

local current: Types.ClientState? = nil

-- Fires with the new state after every snapshot.
StateController.changed = Signal.new() :: Signal.Signal<Types.ClientState>
-- Fires once, the first time a snapshot arrives.
StateController.ready = Signal.new() :: Signal.Signal<Types.ClientState>

function StateController.get(): Types.ClientState?
	return current
end

-- Yields until the first snapshot has arrived.
function StateController.waitForState(): Types.ClientState
	if current then
		return current
	end
	return StateController.ready:Wait()
end

function StateController.init()
	Net.event("StateSnapshot").OnClientEvent:Connect(function(state: Types.ClientState)
		local first = current == nil
		current = state
		if first then
			StateController.ready:Fire(state)
		end
		StateController.changed:Fire(state)
	end)
end

function StateController.start()
	Net.event("RequestSnapshot"):FireServer()
end

return StateController
