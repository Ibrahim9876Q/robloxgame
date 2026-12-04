--!strict
local ShakeMath = {}

function ShakeMath.stack(current: number, impulse: number): number
	local nextTrauma = math.max(current, impulse) + math.min(current, impulse) * 0.22
	return math.min(1, math.max(current, impulse * 1.22), nextTrauma)
end

function ShakeMath.decay(trauma: number, perSecond: number, delta: number): number
	return math.max(0, trauma - perSecond * math.max(0, delta))
end

function ShakeMath.amplitude(trauma: number, intensity: number, reduced: boolean): number
	return trauma * trauma * intensity * (if reduced then 0.5 else 1)
end

function ShakeMath.fovEnvelope(elapsed: number, duration: number): number
	local attack = math.min(0.065, duration * 0.3)
	if elapsed <= attack then
		return if attack > 0 then math.max(0, elapsed / attack) else 0
	end
	local tail = math.clamp(1 - (elapsed - attack) / (duration - attack), 0, 1)
	return tail * tail
end

return ShakeMath
