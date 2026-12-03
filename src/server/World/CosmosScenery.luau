--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local ModelKit = require(script.Parent.ModelKit)
local Props = require(script.Parent.Props)

local Scenery = {}
local WARM = Color3.fromRGB(255, 201, 146)

function Scenery.build(island: Ground.Island, floor: number, seed: number, altarCourt: Vector2?)
	local parent = Build.folder(island.geometry, "Rim Gardens")
	local rng = Random.new(765 + seed * 67)
	local radius = island.radius
	local stone = island.stone:Lerp(Build.charcoal, 0.31)
	for index = 1, 7 do
		local angle = (index + 0.23) * 2 * math.pi / 7
		local x, z = math.cos(angle), math.sin(angle)
		if z > 0.74 and math.abs(x) < 0.58 then
			continue
		end
		local offset = radius * rng:NextNumber(0.82, 0.9)
		local point = Vector2.new(x, z) * offset
		if altarCourt and (point - altarCourt).Magnitude < 33 then
			continue
		end
		local foot = Ground.at(island, point.X, 0, point.Y)
		local pose = CFrame.lookAt(foot, Vector3.new(island.frame.X, foot.Y, island.frame.Z))
		Build.wedge(
			parent,
			"Weathered Escarpment",
			Vector3.new(radius * 0.18, rng:NextNumber(5, 14), radius * 0.17),
			pose * CFrame.new(0, 0.7, 2.2) * CFrame.Angles(0, math.pi, 0.13),
			Enum.Material.Rock,
			stone
		)
		if index % 2 == 0 then
			Props.rock(parent, pose * Vector3.new(-3.2, 0, -4), 1.95, rng)
		end
		if index % 2 == 0 then
			if floor == 3 and index % 4 == 0 then
				Ground.crystal(
					island,
					pose * Vector3.new(3.5, 0.1, -4),
					rng:NextNumber(9, 16),
					2.8,
					pose.Rotation
				)
			else
				local lush = if floor == 2 then ModelKit.place("LushTree", pose, 0.9) else nil
				if lush then
					lush.Parent = parent
				else
					Props.crystalTree(
						parent,
						pose * Vector3.new(3.5, 0, -3),
						rng:NextNumber(10, 16),
						rng
					)
				end
			end
		else
			Props.lantern(parent, pose * Vector3.new(1.8, 0, -5), WARM, false)
		end
		if index % 3 == 0 then
			local bench = ModelKit.place("Bench", pose * CFrame.new(-1.7, 0, -7))
			if bench then
				bench.Parent = parent
			else
				Build.part(
					parent,
					"Observation Bench",
					Vector3.new(4.8, 0.5, 1.7),
					pose * CFrame.new(-1.7, 1.05, -7),
					Enum.Material.Slate,
					Build.ash
				)
				for _, side in { -1, 1 } do
					Build.part(
						parent,
						"Bench Leg",
						Vector3.new(0.5, 0.9, 1.55),
						pose * CFrame.new(-1.7 + side * 1.7, 0.45, -7),
						Enum.Material.Basalt,
						Build.charcoal
					)
				end
			end
		end
	end
end

return Scenery
