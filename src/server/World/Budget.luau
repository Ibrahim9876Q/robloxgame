--!strict
-- Reports the static world budget. It only WARNS: a budget overrun must never stop the world
-- from building (an assert here once left live servers with no map at all).

local Budget = {}

local MAX_PARTS = 6000
local MAX_LIGHTS = 40
local MAX_SHADOWS = 4

function Budget.audit(world: Instance)
	local parts = 0
	local lights = 0
	local shadows = 0
	local beams = 0
	local particleRate = 0
	local flagged = 0
	for _, child in world:GetDescendants() do
		if child:IsA("BasePart") then
			parts += 1
			if not child.CanCollide and (child.CanQuery or child.CanTouch or child.CastShadow) then
				flagged += 1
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
	if parts > MAX_PARTS or lights > MAX_LIGHTS or shadows > MAX_SHADOWS then
		warn(
			string.format(
				"[World] over budget: %d/%d parts, %d/%d lights, %d/%d shadowed",
				parts,
				MAX_PARTS,
				lights,
				MAX_LIGHTS,
				shadows,
				MAX_SHADOWS
			)
		)
	end
	if flagged > 0 then
		warn(`[World] {flagged} non-colliding parts still have query/touch/shadow enabled`)
	end
end

return Budget
