--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)

local CosmosLighting = {}

-- Low, wide pools overlap at the paths and activity courts. Keep the fill close
-- to neutral so saturated local materials and the accent lights stay legible.
local FILLS = {
	Vector2.new(-47, 49),
	Vector2.new(53, 54),
	Vector2.new(0, 84),
	Vector2.new(-53, -20),
	Vector2.new(0, -2),
	Vector2.new(53, 10),
	Vector2.new(-59, -60),
	Vector2.new(59, -58),
	Vector2.new(0, -81),
	Vector2.new(-88, 10),
	Vector2.new(90, 0),
}

function CosmosLighting.build(island: Ground.Island, brightnessScale: number)
	local rig = Build.model(island.geometry, "Island Lighting", Enum.ModelStreamingMode.Atomic)
	rig.PrimaryPart = Build.anchor(rig, "Center", Vector3.one, island.frame)
	local cream = Color3.fromRGB(248, 242, 234)
	local color = cream:Lerp(island.accent, 0.19)
	for _, position in FILLS do
		local height = 19
		local support = Build.anchor(
			rig,
			"Fill Mount",
			Vector3.one,
			CFrame.new(Ground.at(island, position.X, height, position.Y))
		)
		local fill = Instance.new("SurfaceLight")
		fill.Name = "Island Fill"
		fill.Enabled = false
		fill.Face = Enum.NormalId.Bottom
		fill.Angle = 157
		fill.Range = 58
		fill.Brightness = 3.05 * brightnessScale
		fill.Color = color
		fill.Shadows = false
		fill.Parent = support
	end
	for _, position in { Vector2.new(-37, 67), Vector2.new(46, 48), Vector2.new(4, -86) } do
		local support = Build.anchor(
			rig,
			"Accent Mount",
			Vector3.one,
			CFrame.new(Ground.at(island, position.X, 6.9, position.Y))
		)
		local accent = Build.pointLight(support, island.accent, 25, 2.1 * brightnessScale)
		accent.Name = "Island Accent"
		accent.Enabled = false
	end
	CollectionService:AddTag(rig, "CosmosLightRig")
end

return CosmosLighting
