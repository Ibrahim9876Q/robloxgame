--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local ModelKit = require(script.Parent.ModelKit)
local Visuals = require(script.Parent.PropVisuals)

local Props = {}

function Props.rock(parent: Instance, position: Vector3, scale: number, rng: Random)
	local packed = ModelKit.place(
		"Rock",
		CFrame.new(position) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
		scale
	)
	if packed then
		packed.Parent = parent
		return
	end
	for index = 1, 3 do
		local offset = Vector3.new(
			rng:NextNumber(-1.5, 1.5),
			rng:NextNumber(0.08, 0.34),
			rng:NextNumber(-1.5, 1.5)
		) * scale
		local frame = CFrame.new(position + offset)
			* CFrame.Angles(
				rng:NextNumber(-0.45, 0.45),
				rng:NextNumber(0, 2 * math.pi),
				rng:NextNumber(-0.5, 0.5)
			)
		local size = Vector3.new(
			rng:NextNumber(1.65, 3.6),
			rng:NextNumber(0.9, 2.15),
			rng:NextNumber(1.75, 3.5)
		) * scale
		Build.wedge(
			parent,
			"Fractured Slate",
			size,
			frame,
			Enum.Material.Slate,
			if index == 1 then Build.slate else Build.charcoal
		)
	end
end

function Props.shard(
	parent: Instance,
	position: Vector3,
	height: number,
	width: number,
	frame: CFrame,
	material: Enum.Material,
	color: Color3
): Part
	return Visuals.place(parent, "shard", CFrame.new(position) * frame, {
		name = "Cut Crystal",
		scale = Vector3.new(width / 0.8, height / 1.0375, width / 0.9),
		material = material,
		color = color,
	})
end

function Props.lantern(parent: Instance, base: Vector3, accent: Color3, lit: boolean?)
	local frame = CFrame.new(base)
	local model = Instance.new("Model")
	model.Name = "Lantern"
	model.WorldPivot = frame
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("MapProp", true)
	local spread = math.max(accent.R, accent.G, accent.B) - math.min(accent.R, accent.G, accent.B)
	local glow = if spread < 0.14 then Color3.fromRGB(255, 206, 135) else accent
	local group = "Lantern " .. tostring(base)
	local finish = Color3.fromRGB(99, 78, 87):Lerp(accent, 0.22)
	for _, proxy in
		{
			{ name = "Lantern Base Proxy", size = Vector3.new(1.6, 0.36, 1.6), y = 0.16 },
			{ name = "Lantern Post Proxy", size = Vector3.new(0.49, 2.26, 0.49), y = 1.4 },
			{ name = "Lantern Hood Proxy", size = Vector3.new(1.65, 0.46, 1.50), y = 3.71 },
		}
	do
		local part = Build.part(
			model,
			proxy.name,
			proxy.size,
			frame * CFrame.new(0, proxy.y, 0),
			Enum.Material.Slate,
			finish
		)
		Visuals.failureFallback(part, group)
	end
	Visuals.place(model, "lantern", frame, {
		name = "Caged Lantern Post",
		color = Color3.fromRGB(245, 223, 208):Lerp(accent, 0.12),
		fallbackGroup = group,
		fallbackShape = "None",
	})
	local lamp = Visuals.place(model, "lantern_glass", frame, {
		name = "Lantern Glass",
		material = Enum.Material.Neon,
		color = glow,
	})
	CollectionService:AddTag(lamp, "FxLantern")
	if lit then
		Build.pointLight(lamp, glow, 21, 1.7)
	end
	model.Parent = parent
end

function Props.arrivalSeal(parent: Instance, center: Vector3, accent: Color3)
	local frame = CFrame.new(center)
	Visuals.place(parent, "arrival_seal", frame, {
		name = "Arrival Seal",
		fallbackShape = "RingY",
		fallbackColor = Build.slate,
	})
	Visuals.place(parent, "arrival_seal_inlay", frame, {
		name = "Arrival Seal Engraving",
		material = Enum.Material.Neon,
		color = accent,
		fallbackShape = "RingY",
	})
end

function Props.portalRing(
	parent: Instance,
	frame: CFrame,
	scale: number,
	accent: Color3,
	prismatic: boolean?
)
	Visuals.place(parent, "lift_portal", frame, {
		name = "Carved Portal Ring",
		scale = scale,
		fallbackColor = Build.charcoal,
		fallbackShape = "RingZ",
	})
	Visuals.place(parent, if prismatic then "tree_portal_inlay" else "lift_portal_inlay", frame, {
		name = "Portal Engraving",
		scale = scale,
		material = Enum.Material.Neon,
		color = if prismatic then nil else accent,
		fallbackColor = accent,
		fallbackShape = "RingZ",
	})
end

function Props.portalHorizon(
	parent: Instance,
	frame: CFrame,
	diameter: number,
	depth: number,
	color: Color3,
	glowing: boolean,
	transparency: number?
)
	Visuals.place(parent, "portal_horizon", frame * CFrame.Angles(-math.pi / 2, 0, 0), {
		name = "Event Horizon",
		scale = Vector3.new(diameter, depth / 1.0125, diameter),
		material = if glowing then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		color = color,
		transparency = transparency,
		fallbackShape = "CylinderY",
	})
end

function Props.pier(
	parent: Instance,
	frame: CFrame,
	height: number,
	width: number,
	broken: boolean?
)
	local cap = if broken then width * 0.66 else 0.3
	Visuals.place(parent, if broken then "broken_pier" else "pier", frame, {
		name = if broken then "Fractured Pier" else "Fluted Pier",
		scale = Vector3.new(
			width / 1.85,
			(height + cap) / (if broken then 9.25 else 8.3),
			width / 1.85
		),
		fallbackColor = Build.slate,
	})
end

function Props.arch(
	parent: Instance,
	frame: CFrame,
	span: number,
	spring: number,
	size: number,
	accent: Color3?
)
	local scale = Vector3.new(span / 9.5, (spring + span * 0.68 + size * 0.44) / 19.2, size / 1.65)
	Visuals.place(parent, "shrine_arch", frame, {
		name = "Shrine Arch",
		scale = scale,
		fallbackColor = Build.slate,
		fallbackShape = "RingZ",
	})
	if accent then
		Visuals.place(parent, "shrine_arch_inlay", frame, {
			name = "Shrine Arch Engraving",
			scale = scale,
			material = Enum.Material.Neon,
			color = accent,
			fallbackShape = "None",
		})
	end
end

function Props.fence(parent: Instance, from: Vector3, to: Vector3)
	for _, height in { 0.98, 2.25 } do
		local offset = Vector3.new(0, height, 0)
		Build.stroke(
			parent,
			"Iron Rail",
			from + offset,
			to + offset,
			0.23,
			0.24,
			Enum.Material.Metal,
			Build.slate
		)
	end
	local count = math.ceil((to - from).Magnitude / 5)
	for index = 0, count do
		local base = CFrame.new(from:Lerp(to, index / count))
		Build.part(
			parent,
			"Iron Picket",
			Vector3.new(0.25, 2.7, 0.25),
			base * CFrame.new(0, 1.35, 0),
			Enum.Material.Metal,
			Build.ash
		)
		Build.part(
			parent,
			"Rail Finial",
			Vector3.new(0.39, 0.39, 0.39),
			base * CFrame.new(0, 2.75, 0) * CFrame.Angles(0, 0, math.pi / 4),
			Enum.Material.Metal,
			Build.ash
		)
	end
end

return Props
