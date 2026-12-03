--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Motion = {}
local binding = "EssenceEffects"
type Update = (now: number, dt: number) -> ()
type Entry = {
	callback: Update,
	interval: number,
	tick: number,
	last: number,
	origin: BasePart?,
	cleanup: RBXScriptConnection,
}

local entries: { [Instance]: Entry } = {}
local bound = false
local reduced = false

function Motion.setReducedEffects(value: boolean)
	reduced = value
end

function Motion.isReduced(): boolean
	return reduced
end

function Motion.floor(y: number): number
	-- The arrival plazas are at 0, 220 and 440 studs.
	return math.clamp(math.floor(y / 220 + 0.5) + 1, 1, 3)
end

function Motion.unwatch(owner: Instance)
	local entry = entries[owner]
	if entry then
		entries[owner] = nil
		entry.cleanup:Disconnect()
	end
	if bound and next(entries) == nil then
		RunService:UnbindFromRenderStep(binding)
		bound = false
	end
end

local function update(dt: number)
	debug.profilebegin("EssenceEffects")
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.CFrame.Position else nil
	for _, entry in entries do
		local interval = entry.interval
		local origin = entry.origin
		if view and origin and interval < 1 / 30 then
			local offset = origin.Position - view
			if offset:Dot(offset) > 3600 then
				interval = 1 / 30
			end
		end
		if interval == 0 then
			entry.callback(now, dt)
		elseif now >= entry.tick then
			local elapsed = now - entry.last
			entry.last = now
			-- Preserve cadence across frames without replaying missed ticks.
			entry.tick = now + interval - math.min(now - entry.tick, interval * 0.5)
			entry.callback(now, elapsed)
		end
	end
	debug.profileend()
end

-- A rate of zero follows the render cadence for camera and character-follow effects.
function Motion.watch(owner: Instance, hz: number, callback: Update, origin: BasePart?)
	if not RunService:IsClient() then
		return
	end
	Motion.unwatch(owner)
	local now = os.clock()
	local interval = if hz > 0 then 1 / hz else 0
	local cleanup = owner.Destroying:Once(function()
		Motion.unwatch(owner)
	end)
	entries[owner] = {
		callback = callback,
		interval = interval,
		tick = now + interval,
		last = now,
		origin = origin or (if owner:IsA("BasePart") then owner else nil),
		cleanup = cleanup,
	}
	if not bound then
		bound = true
		RunService:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value + 1, update)
	end
	callback(now, 0)
end

return Motion
