--!strict

local RunService = game:GetService("RunService")

local Spatial = require(script.Parent.Spatial)

local Particles = {}
local WORLD_LIMIT = 400
local AMBIENT_LIMIT = 96
type Entry = {
	emitter: ParticleEmitter,
	radius: number?,
	rate: number,
	applied: number,
	writing: boolean?,
	distance: number,
	connections: { RBXScriptConnection },
}

local function nearer(a: Entry, b: Entry): boolean
	return a.distance < b.distance
end

local function clear(emitter: ParticleEmitter)
	if emitter.Enabled then
		emitter.Enabled = false
		emitter:Clear()
	end
end

local function setRate(entry: Entry, rate: number): number
	if math.abs(entry.applied - rate) > 1e-5 then
		entry.writing = true
		entry.emitter.Rate = rate
		entry.applied = entry.emitter.Rate
		entry.writing = false
	end
	return entry.applied
end

local function distanceTo(emitter: ParticleEmitter, camera: Vector3): number
	local carrier = emitter.Parent
	local position: Vector3
	if carrier and carrier:IsA("Attachment") then
		position = carrier.WorldPosition
	elseif carrier and carrier:IsA("BasePart") then
		position = carrier.Position
	else
		return math.huge
	end
	local delta = position - camera
	return delta:Dot(delta)
end

function Particles.track(world: Instance): ((Vector3?, boolean) -> (), () -> ())
	local tracked: { [ParticleEmitter]: Entry } = {}
	local eligible: { Entry } = {}
	local camera: Vector3?
	local reduced = false
	local closed = false
	local queued = false
	local studio = RunService:IsStudio()
	local lastLog = -math.huge
	local loggedCount, loggedRate, loggedReduced = -1, -1, false

	local function rebalance()
		table.clear(eligible)
		local requested = 0
		for emitter, entry in tracked do
			-- Another controller can set Rate between observer callbacks.
			local current = emitter.Rate
			if current ~= entry.applied then
				entry.rate, entry.applied = current, current
			end
			local radius = entry.radius
			if radius then
				entry.distance = if camera then distanceTo(emitter, camera) else math.huge
				if entry.distance <= radius * radius and entry.rate > 0 then
					table.insert(eligible, entry)
				else
					clear(emitter)
				end
			elseif emitter.Enabled then
				requested += entry.rate
			end
		end

		local scale, remaining = Spatial.reserve(requested, WORLD_LIMIT, AMBIENT_LIMIT)
		local count, ambientCount, rate, ambientRate = 0, 0, 0, 0
		-- Keep gameplay, prop and tree controllers in charge of their own on/off state.
		for emitter, entry in tracked do
			if not entry.radius then
				if emitter.Enabled and entry.rate > 0 then
					count += 1
					rate += setRate(entry, entry.rate * scale)
				else
					setRate(entry, entry.rate)
				end
			end
		end

		remaining = math.min(remaining, math.max(0, WORLD_LIMIT - rate))
		table.sort(eligible, nearer)
		for _, entry in eligible do
			local desired = entry.rate * (if reduced then 0.5 else 1)
			local emitter = entry.emitter
			if desired <= remaining then
				local actual = setRate(entry, desired)
				emitter.Enabled = true
				ambientCount += 1
				ambientRate += actual
				remaining -= actual
			else
				clear(emitter)
			end
		end

		if studio then
			local now = os.clock()
			local totalCount, totalRate = count + ambientCount, rate + ambientRate
			if
				(now - lastLog > 60 or loggedReduced ~= reduced)
				and (
					totalCount ~= loggedCount
					or math.abs(totalRate - loggedRate) > 0.1
					or loggedReduced ~= reduced
				)
			then
				lastLog, loggedCount, loggedRate, loggedReduced =
					now, totalCount, totalRate, reduced
				print(
					string.format(
						"[Phase11 Atmosphere] World %d emitters at %.1f/400 per second (%d ambient at %.1f/s, Reduced Effects %s)",
						totalCount,
						totalRate,
						ambientCount,
						ambientRate,
						tostring(reduced)
					)
				)
			end
		end
	end

	local function queue()
		if queued or closed then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if not closed then
				rebalance()
			end
		end)
	end

	local function add(instance: Instance)
		if not instance:IsA("ParticleEmitter") or tracked[instance] then
			return
		end
		local radius = instance:GetAttribute("AmbientRadius")
		local entry: Entry = {
			emitter = instance,
			radius = if typeof(radius) == "number" and radius > 0
				then math.min(radius, 250)
				else nil,
			rate = instance.Rate,
			applied = instance.Rate,
			distance = 0,
			connections = {},
		}
		tracked[instance] = entry
		table.insert(
			entry.connections,
			instance:GetPropertyChangedSignal("Rate"):Connect(function()
				if not entry.writing and instance.Rate ~= entry.applied then
					entry.rate, entry.applied = instance.Rate, instance.Rate
					queue()
				end
			end)
		)
		if not entry.radius then
			table.insert(
				entry.connections,
				instance:GetPropertyChangedSignal("Enabled"):Connect(queue)
			)
		end
		queue()
	end

	local function remove(instance: Instance)
		if not instance:IsA("ParticleEmitter") then
			return
		end
		local entry = tracked[instance]
		if entry then
			tracked[instance] = nil
			for _, connection in entry.connections do
				connection:Disconnect()
			end
			if entry.radius then
				clear(instance)
			end
			setRate(entry, entry.rate)
			queue()
		end
	end

	local added = world.DescendantAdded:Connect(add)
	local removing = world.DescendantRemoving:Connect(remove)
	for _, instance in world:GetDescendants() do
		add(instance)
	end
	return function(position: Vector3?, lowEffects: boolean)
		camera, reduced = position, lowEffects
		rebalance()
	end, function()
		closed = true
		added:Disconnect()
		removing:Disconnect()
		for emitter in tracked do
			remove(emitter)
		end
	end
end

return Particles
