--!strict
local Motion = require(script.Parent.Motion)

local WorldHardware = {}
type Hardware = Light | Beam | ParticleEmitter
type Record = { effect: Hardware, position: Vector3, floor: number, distance: number }
local MAX_STATIC_LIGHTS = 20
local MAX_STATIC_PARTICLE_RATE = 62
local RANGE = 150

local function distanceOrder(a: Record, b: Record): boolean
	return a.distance < b.distance
end

local function setEnabled(effect: Hardware, enabled: boolean)
	if effect:IsA("Light") then
		effect.Enabled = enabled
		return
	end
	if effect:IsA("Beam") then
		effect.Enabled = enabled
		return
	end
	if effect:IsA("ParticleEmitter") and effect.Enabled ~= enabled then
		effect.Enabled = enabled
		if not enabled then
			effect:Clear()
		end
	end
end

function WorldHardware.track(world: Instance): ((Vector3, number, boolean) -> (), () -> ())
	local tracked: { [Instance]: Record } = {}
	local visible: { Record } = {}
	local connections: { RBXScriptConnection } = {}
	local function add(item: Instance)
		if
			not (item:IsA("Light") or item:IsA("Beam") or item:IsA("ParticleEmitter"))
			or not item.Enabled
		then
			return
		end
		local parent = item.Parent
		local position: Vector3
		if parent and parent:IsA("Attachment") then
			position = parent.WorldPosition
		elseif parent and parent:IsA("BasePart") then
			position = parent.Position
		else
			return
		end
		local record =
			{ effect = item, position = position, floor = Motion.floor(position.Y), distance = 0 }
		tracked[item] = record
		setEnabled(item, false)
	end
	local function remove(item: Instance)
		local record = tracked[item]
		if record then
			setEnabled(record.effect, true)
			tracked[item] = nil
		end
	end
	local container = world:FindFirstChild("Geometry")
	if container then
		for _, item in container:GetDescendants() do
			add(item)
		end
		table.insert(connections, container.DescendantAdded:Connect(add))
		table.insert(connections, container.DescendantRemoving:Connect(remove))
	end
	return function(position, floor, reduced)
		table.clear(visible)
		for _, record in tracked do
			local delta = record.position - position
			record.distance = delta:Dot(delta)
			if record.floor == floor and record.distance < RANGE * RANGE then
				table.insert(visible, record)
			else
				setEnabled(record.effect, false)
			end
		end
		table.sort(visible, distanceOrder)
		local lights, rate, beams = 0, 0, 0
		for _, record in visible do
			local effect = record.effect
			local enabled = false
			if effect:IsA("Light") then
				enabled = lights < MAX_STATIC_LIGHTS
				lights += 1
			elseif effect:IsA("Beam") then
				enabled = beams < 52
				beams += 1
			elseif effect:IsA("ParticleEmitter") then
				enabled = not reduced and rate + effect.Rate <= MAX_STATIC_PARTICLE_RATE
				if enabled then
					rate += effect.Rate
				end
			end
			setEnabled(effect, enabled)
		end
	end, function()
		for _, connection in connections do
			connection:Disconnect()
		end
		for item in tracked do
			remove(item)
		end
	end
end

return WorldHardware
