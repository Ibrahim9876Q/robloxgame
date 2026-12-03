--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Fx = require(script.Parent.Primitives)

local EssenceLights = {}

local MAX_LIGHTS = 12
local REFRESH_INTERVAL = 0.2

type Candidate = {
	pivot: BasePart,
	color: Color3,
	distance: number,
	selected: boolean,
	lamp: Attachment?,
}

local candidates: { [BasePart]: Candidate } = {}
local ranked: { Candidate } = {}
local heartbeat: RBXScriptConnection?

local function release(candidate: Candidate)
	local lamp = candidate.lamp
	if lamp then
		candidate.lamp = nil
		lamp:Destroy()
	end
end

local function nearer(a: Candidate, b: Candidate): boolean
	return a.distance < b.distance
end

local function refresh()
	local camera = Workspace.CurrentCamera
	local position = if camera then camera.CFrame.Position else nil
	table.clear(ranked)
	for pivot, candidate in candidates do
		candidate.selected = false
		if position and pivot:IsDescendantOf(Workspace) then
			local delta = pivot.Position - position
			candidate.distance = delta:Dot(delta)
			table.insert(ranked, candidate)
		end
	end
	table.sort(ranked, nearer)
	local count = math.min(#ranked, MAX_LIGHTS)
	for i = 1, count do
		ranked[i].selected = true
	end
	for _, candidate in candidates do
		if not candidate.selected then
			release(candidate)
		end
	end
	for i = 1, count do
		local candidate = ranked[i]
		if not candidate.lamp then
			local lamp = Fx.attach(candidate.pivot, Vector3.new(0, -0.18, 0))
			Fx.light(lamp, candidate.color, 6.2, 0.55).Name = "EssencePointLight"
			candidate.lamp = lamp
		end
	end
	table.clear(ranked)
end

function EssenceLights.track(pivot: BasePart, color: Color3)
	local candidate: Candidate = { pivot = pivot, color = color, distance = 0, selected = false }
	candidates[pivot] = candidate
	pivot.Destroying:Once(function()
		candidates[pivot] = nil
		release(candidate)
		if next(candidates) == nil and heartbeat then
			heartbeat:Disconnect()
			heartbeat = nil
		end
	end)
	if not heartbeat then
		local remaining = 0
		heartbeat = RunService.Heartbeat:Connect(function(dt)
			remaining -= dt
			if remaining <= 0 then
				remaining = REFRESH_INTERVAL
				refresh()
			end
		end)
	end
end

return EssenceLights
