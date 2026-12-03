--!strict
local Fx = require(script.Parent.Primitives)
local Motion = require(script.Parent.Motion)
local Sigil = require(script.Parent.Sigil)
local Textures = require(script.Parent.Textures)

local fullTurn = math.pi * 2

local function barrier(anchor: BasePart, color: Color3, reduced: boolean): Part
	local pivot = Fx.pivot("BarrierShimmerVFX", anchor.CFrame, anchor)
	local palette = ColorSequence.new(color:Lerp(Fx.white, 0.53), color)
	local size = anchor.Size
	local half = size * 0.5
	local face = half.Z + 0.08
	local mask = NumberSequence.new(0.18)
	for _, z in { face, -face } do
		local corners = {
			Fx.attach(pivot, Vector3.new(-half.X, -half.Y, z)),
			Fx.attach(pivot, Vector3.new(half.X, -half.Y, z)),
			Fx.attach(pivot, Vector3.new(half.X, half.Y, z)),
			Fx.attach(pivot, Vector3.new(-half.X, half.Y, z)),
		}
		for i, point in corners do
			local trace = Fx.beam(
				point,
				corners[i % #corners + 1],
				palette,
				if reduced then 0.12 else 0.21,
				if reduced then 0.12 else 0.21
			)
			trace.Transparency = mask
		end
	end
	if reduced then
		return pivot
	end

	local membrane = Fx.part("WardMembrane", size + Vector3.new(0, 0, 0.14), pivot.CFrame, color, 1)
	membrane.Parent = pivot
	local waveInfo = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	for _, normal in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Sigil.surface(membrane, normal)
		local radial = Sigil.image(surface, "glow", color, 0.77, 0.52, 1)
		local rune = Sigil.image(surface, "rune", color:Lerp(Fx.white, 0.55), 0.82, 0.22, 2)
		Sigil.spin(rune, if normal == Enum.NormalId.Front then 20 else -20)
		Fx.tween(radial, waveInfo, { ImageTransparency = 0.72, Size = UDim2.fromScale(0.92, 0.92) })
	end

	local sweeps: { Attachment } = table.create(8)
	for i = 1, 4 do
		local a = Fx.attach(pivot, Vector3.zero)
		local b = Fx.attach(pivot, Vector3.zero)
		sweeps[i * 2 - 1] = a
		sweeps[i * 2] = b
		local current = Fx.beam(a, b, palette, 0.99, 0.22)
		Textures.bind(current, "ray")
		current.TextureSpeed = 0
		current.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.3),
			NumberSequenceKeypoint.new(0.85, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	for _, sign in { -1, 1 } do
		local origin = Fx.attach(pivot, Vector3.new(0, -half.Y + 0.4, sign * face))
		local stars = Fx.particles(
			origin,
			Fx.spark,
			palette,
			10,
			NumberRange.new(0.9, 1.7),
			NumberRange.new(5, 9),
			NumberSequence.new(0.52, 0.06)
		)
		Textures.bind(stars, "star")
		stars.SpreadAngle = Vector2.new(65, 33)
	end
	Motion.watch(pivot, 24, function(t)
		for i = 1, 4 do
			local y = ((t * 0.28 + (i % 2) * 0.47) % 1) * size.Y - half.Y
			local z = if i <= 2 then face else -face
			sweeps[i * 2 - 1].Position = Vector3.new(-half.X, y, z)
			sweeps[i * 2].Position = Vector3.new(
				half.X,
				math.clamp(y + 1.3 * math.sin(t * 2 + i * fullTurn / 4), -half.Y, half.Y),
				z
			)
		end
	end)
	return pivot
end

return barrier
