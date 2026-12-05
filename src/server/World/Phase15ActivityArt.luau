--!strict

local Mesh = game:GetService("ReplicatedStorage").Shared.Mesh
local Placement = require(Mesh.BakedPlacement)

local Art = {}
local iron = Color3.fromRGB(66, 73, 99)
local brass = Color3.fromRGB(164, 124, 74)
local ice = Color3.fromRGB(79, 176, 203)

local function prop(
	parent: Instance,
	frame: CFrame,
	key: string,
	name: string,
	options: Placement.Props
): Part
	options.parent = parent
	options.cframe = frame
	options.name = name
	return assert(Placement.place("phase15/" .. key, options), "Missing Blender asset " .. key)
end

function Art.starfall(parent: Instance, frame: CFrame)
	prop(parent, frame, "star_armillary", "Starfall Armillary", {
		fallbackColor = brass,
		fallbackShape = "RingZ",
	})
	prop(parent, frame, "star_armillary_light", "Armillary Graduations", {
		material = Enum.Material.Neon,
		fallbackShape = "None",
	})
end

function Art.lunarRefinery(parent: Instance, frame: CFrame)
	prop(parent, frame, "lunar_refinery", "Moonstone Refinery", {
		fallbackColor = iron,
	})
	prop(parent, frame, "lunar_refinery_light", "Refinery Intake Lights", {
		material = Enum.Material.Neon,
		fallbackShape = "None",
	})
end

function Art.comet(parent: Instance, frame: CFrame)
	prop(parent, frame, "comet_radar", "Comet Radar", {
		fallbackColor = ice,
		fallbackShape = "CylinderY",
	})
	prop(parent, frame, "comet_radar_light", "Radar Lens", {
		material = Enum.Material.Neon,
		fallbackShape = "None",
	})
end

function Art.cometImpact(parent: Instance, frame: CFrame)
	prop(parent, frame, "comet_impact", "Fractured Impact Rim", {
		fallbackShape = "None",
	})
	prop(parent, frame, "comet_impact_light", "Frozen Impact Vein", {
		material = Enum.Material.Neon,
		fallbackColor = ice,
		fallbackShape = "RingY",
	})
end

return Art
