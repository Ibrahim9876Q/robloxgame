--!strict
local BlenderVfx = require(script.Parent.BlenderVfx)

local ClassAuraMeshes = {}
type Update = (number, number) -> ()
type Style =
	{ asset: BlenderVfx.Asset, height: number, spin: number, tilt: number, opacity: number }

local styles: { [string]: Style } = {
	demon = { asset = "demon", height = 0.85, spin = -0.92, tilt = 0.23, opacity = 0.19 },
	celestial = { asset = "celestial", height = 5.64, spin = 0.51, tilt = 0.43, opacity = 0.44 },
	abyssal = { asset = "abyssal_disk", height = 6.47, spin = -0.58, tilt = 0.66, opacity = 0.16 },
	prism = { asset = "prism", height = 3.25, spin = 0.69, tilt = 0, opacity = 0.43 },
	solar = { asset = "solar", height = 0.64, spin = 0.77, tilt = 0.10, opacity = 0.13 },
	arcanist = { asset = "arcanist", height = 5.3, spin = 0.54, tilt = 0.11, opacity = 0.18 },
	wanderer = { asset = "wanderer", height = 2.35, spin = 0.69, tilt = 0.17, opacity = 0.67 },
}

function ClassAuraMeshes.uses(classId: string, asset: string): boolean
	local style = styles[classId] or styles.wanderer
	return asset == style.asset
		or (classId == "abyssal" and asset == "abyssal_core")
		or (classId == "celestial" and asset == "celestial_planet")
end

function ClassAuraMeshes.apply(
	pivot: BasePart,
	classId: string,
	primary: Color3,
	full: boolean
): Update?
	local style = styles[classId] or styles.wanderer
	local addOn: BlenderVfx.Asset? = if classId == "celestial"
		then "celestial_planet"
		elseif classId == "abyssal" then "abyssal_core"
		else nil
	if full and classId ~= "wanderer" then
		BlenderVfx.ready("shockwave")
	end
	local primaryReady = BlenderVfx.ready(style.asset)
	local secondaryReady = addOn == nil or BlenderVfx.ready(addOn)
	if not (primaryReady and secondaryReady) then
		return nil
	end
	local hero = BlenderVfx.clone(style.asset)
	if not hero then
		return nil
	end
	hero.part.Transparency = math.min(0.88, style.opacity + (if full then 0 else 0.15))
	if classId == "wanderer" or classId == "celestial" then
		hero.part.Material = Enum.Material.ForceField
	end
	hero.part.Name = "BlenderClassAura"
	hero.part.Parent = pivot
	local secondary = if addOn then BlenderVfx.clone(addOn) else nil
	if secondary then
		secondary.part.Name = if classId == "abyssal" then "Abyssal Core" else "Orbiting Planet"
		secondary.part.Parent = pivot
	end
	local inscribedRings: { BlenderVfx.Piece } = {}
	if classId == "arcanist" and full then
		for i = 1, 2 do
			local reticle = BlenderVfx.clone("arcanist")
			if reticle then
				reticle.part.Transparency = 0.19 + i * 0.12
				reticle.part.Parent = pivot
				table.insert(inscribedRings, reticle)
			end
		end
	end
	local ripple = if full and classId ~= "wanderer" then BlenderVfx.clone("shockwave") else nil
	if ripple then
		ripple.part.Color = primary
		ripple.part.Transparency = 1
		ripple.part.Parent = pivot
	end

	local appliedScale = 0
	return function(now: number, scale: number)
		if math.abs(scale - appliedScale) > 0.025 then
			appliedScale = scale
			BlenderVfx.resize(hero, Vector3.one * scale)
			if secondary then
				BlenderVfx.resize(secondary, Vector3.one * scale)
			end
			for i, reticle in inscribedRings do
				BlenderVfx.resize(reticle, Vector3.one * scale * (0.91 - 0.17 * i))
			end
		end
		local rise = style.height * math.max(0.83, scale)
		local angle = now * style.spin
		local axis = pivot.CFrame * CFrame.new(0, rise + 0.11 * math.sin(now * 1.7), 0)
		local orientation = CFrame.Angles(style.tilt * math.sin(angle * 0.51), angle, style.tilt)
		hero.part:PivotTo(axis * orientation)
		for i, reticle in inscribedRings do
			local phase = if i % 2 == 0 then angle * 1.47 else -angle * 1.73
			reticle.part:PivotTo(
				axis * CFrame.new(0, i * 0.78 * scale, 0) * CFrame.Angles(-0.09, phase, 0.12)
			)
		end
		if secondary then
			if classId == "celestial" then
				local phase = now * 0.87
				secondary.part:PivotTo(
					axis
						* CFrame.new(
							math.cos(phase) * 2.63 * scale,
							0.39 * math.sin(phase * 2),
							math.sin(phase) * 2.63 * scale
						)
						* CFrame.Angles(0.31, -phase * 0.71, -0.17)
				)
			else
				secondary.part:PivotTo(axis * CFrame.Angles(0, now * 0.29, 0))
			end
		end
		if ripple then
			local life = (now + 0.4) % 3.4
			if life < 0.73 then
				local progress = life / 0.73
				local width = (1.85 + 2.71 * (1 - (1 - progress) ^ 2)) * scale
				BlenderVfx.resize(ripple, Vector3.new(width, 1, width))
				ripple.part:PivotTo(
					pivot.CFrame * CFrame.new(0, 0.24, 0) * CFrame.Angles(0, angle * 0.2, 0)
				)
				ripple.part.Transparency = 0.43 + 0.57 * progress
			elseif ripple.part.Transparency < 1 then
				ripple.part.Transparency = 1
			end
		end
	end
end

return ClassAuraMeshes
