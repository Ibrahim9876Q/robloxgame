--!strict

local Budget = {}

function Budget.audit(world: Instance)
	local parts = 0
	local lights = 0
	local shadows = 0
	local beams = 0
	local particleRate = 0
	for _, child in world:GetDescendants() do
		if child:IsA("BasePart") then
			parts += 1
			if not child.CanCollide then
				assert(
					not child.CanQuery and not child.CanTouch and not child.CastShadow,
					child:GetFullName()
				)
			end
		elseif child:IsA("Light") then
			lights += 1
			if child.Shadows then
				shadows += 1
			end
		elseif child:IsA("Beam") and child.Enabled then
			beams += 1
		elseif child:IsA("ParticleEmitter") and child.Enabled then
			particleRate += child.Rate
		end
	end
	print(
		string.format(
			"[World] %d parts, %d static lights (%d shadowed), %d beams, %.1f particles/s",
			parts,
			lights,
			shadows,
			beams,
			particleRate
		)
	)
	assert(
		parts <= 6000 and lights <= 40 and shadows <= 4,
		"World exceeds the Phase 9 static budget"
	)
end

return Budget
