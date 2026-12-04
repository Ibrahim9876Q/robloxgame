--!strict

local Stats = game:GetService("Stats")
local Motion = require(game:GetService("ReplicatedStorage").Shared.Effects.Motion)
local Hydrator = require(script.Parent.Hydrator)

local HydrationProfile = {}

local function meshMB(): number
	return if Stats.MemoryTrackingEnabled
		then Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsMeshParts)
		else 0
end

function HydrationProfile.wrap(
	mode: string,
	update: (Vector3?) -> (),
	snapshot: () -> Hydrator.Snapshot
): (Vector3?) -> ()
	local started = 0
	local baseline, peak, meshBaseline = 0, 0, 0
	local firstSettled: number? = nil
	local settled = false
	local previous: Hydrator.Snapshot? = nil
	return function(position)
		if settled or not position or Motion.floor(position.Y) ~= 2 then
			started, firstSettled, previous = 0, nil, nil
			update(position)
			return
		end
		local startTime = started
		if startTime == 0 then
			baseline = Stats:GetTotalMemoryUsageMb()
			peak, meshBaseline = baseline, meshMB()
			startTime = os.clock()
			started = startTime
		end
		update(position)
		local state = snapshot()
		local now = os.clock()
		local memory = Stats:GetTotalMemoryUsageMb()
		peak = math.max(peak, memory)
		if state.pending > 0 or state.hydrated + state.failed == 0 then
			firstSettled = nil
			previous = nil
			return
		end
		if
			not previous
			or state.eligible ~= previous.eligible
			or state.hydrated ~= previous.hydrated
			or state.failed ~= previous.failed
			or state.templates ~= previous.templates
		then
			firstSettled, previous = now, state
			return
		end
		if firstSettled and now - firstSettled >= 0.75 then
			settled = true
			local omitted = state.eligible - state.hydrated - state.failed
			print(
				string.format(
					"[BakedMeshProfile] floor=2 mode=%s settle=%.3fs eligible=%d meshes=%d unique=%d failed=%d capped=%d clientMB=%.2f->%.2f peakMB=%.2f graphicsMeshMB=%s",
					mode,
					firstSettled - startTime,
					state.eligible,
					state.hydrated,
					state.templates,
					state.failed,
					omitted,
					baseline,
					memory,
					peak,
					if Stats.MemoryTrackingEnabled
						then string.format("%.2f->%.2f", meshBaseline, meshMB())
						else "unavailable"
				)
			)
		end
	end
end

return HydrationProfile
