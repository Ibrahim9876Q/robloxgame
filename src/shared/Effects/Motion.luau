--!strict
local RunService = game:GetService("RunService")

local Motion = {}

type Update = (now: number) -> ()
type Entry =
	{ callback: Update, interval: number, nextUpdate: number, cleanup: RBXScriptConnection }

local entries: { [Instance]: Entry } = {}
local heartbeat: RBXScriptConnection?
local reduced = false

function Motion.setReducedEffects(value: boolean)
	reduced = value
end

function Motion.isReduced(): boolean
	return reduced
end

function Motion.unwatch(owner: Instance)
	local entry = entries[owner]
	if entry then
		entries[owner] = nil
		entry.cleanup:Disconnect()
	end
	if next(entries) == nil and heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
end

function Motion.watch(owner: Instance, hz: number, callback: Update)
	Motion.unwatch(owner)
	local now = os.clock()
	local cleanup = owner.Destroying:Once(function()
		Motion.unwatch(owner)
	end)
	entries[owner] =
		{ callback = callback, interval = 1 / hz, nextUpdate = now + 1 / hz, cleanup = cleanup }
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
	callback(now)
end

return Motion
