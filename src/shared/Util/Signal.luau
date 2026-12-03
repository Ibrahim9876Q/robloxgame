--!strict
-- Minimal typed signal. Connections are disconnected with :Disconnect().

export type Connection = { Disconnect: (self: Connection) -> (), Connected: boolean }

export type Signal<T...> = {
	Connect: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
	Wait: (self: Signal<T...>) -> T...,
	DisconnectAll: (self: Signal<T...>) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local handlers: { [any]: (T...) -> () } = {}
	local signal = {} :: any

	local function connect(_: any, fn: (T...) -> ()): Connection
		local conn = { Connected = true } :: any
		conn.Disconnect = function(_: any)
			if conn.Connected then
				conn.Connected = false
				handlers[conn] = nil
			end
		end
		handlers[conn] = fn
		return conn
	end

	local function once(_: any, fn: (T...) -> ()): Connection
		local conn: Connection
		conn = connect(nil, function(...: T...)
			conn:Disconnect()
			fn(...)
		end)
		return conn
	end

	signal.Connect = connect
	signal.Once = once
	signal.Fire = function(_: any, ...: T...)
		for conn, fn in table.clone(handlers) do
			if conn.Connected then
				task.spawn(fn, ...)
			end
		end
	end
	signal.Wait = function(_: any): T...
		local thread = coroutine.running()
		once(nil, function(...: T...)
			task.spawn(thread, ...)
		end)
		return coroutine.yield()
	end
	signal.DisconnectAll = function(_: any)
		for conn in table.clone(handlers) do
			conn:Disconnect()
		end
	end

	return signal :: Signal<T...>
end

return Signal
