--!strict
local RunService = game:GetService("RunService")

local Motion = {}

type Update = (now: number) -> ()
type Entry = { callback: Update, interval: number, nextUpdate: number }

local entries: { [Instance]: Entry } = {}
local heartbeat: RBXScriptConnection?
local reduced = false

function Motion.setReducedEffects(value: boolean)
	reduced = value
end

function Motion.isReduced(): boolean
	return reduced
end

function Motion.watch(owner: Instance, hz: number, callback: Update)
	local now = os.clock()
	callback(now)
	entries[owner] = { callback = callback, interval = 1 / hz, nextUpdate = now + 1 / hz }
	owner.Destroying:Once(function()
		entries[owner] = nil
		if next(entries) == nil and heartbeat then
			heartbeat:Disconnect()
			heartbeat = nil
		end
	end)
	if not heartbeat then
		heartbeat = RunService.Heartbeat:Connect(function()
			local time = os.clock()
			for _, entry in entries do
				if time >= entry.nextUpdate then
					entry.nextUpdate = time + entry.interval
					entry.callback(time)
				end
			end
		end)
	end
end

return Motion
