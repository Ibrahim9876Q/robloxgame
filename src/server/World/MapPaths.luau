--!strict
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)

local Paths = {}
local POINT = Vector2.new
local treeSpurs: { [string]: { Vector2 } } = {
	galaxy = { POINT(-27, 27), POINT(-18, -32) },
	lunar = { POINT(-25, 27), POINT(-19, -13) },
	comet = { POINT(-23, 30), POINT(-24, -26) },
	solar = { POINT(-22, -13) },
	nebula = { POINT(-20, 13), POINT(-20, -40) },
	void = { POINT(-27, 2) },
	constellation = { POINT(-24, -13) },
}
local interiors: { [string]: { Vector2 } } = {
	storm_spire = { POINT(0, 38), POINT(0, 17) },
	twilight_field = { POINT(0, 48), POINT(0, 34) },
	rift = { POINT(0, 39), POINT(0, -3) },
	astral_field = { POINT(0, 70), POINT(-11, 61), POINT(-8, 45), POINT(-8, 18) },
	rune_sanctum = { POINT(0, 43), POINT(0, 25), POINT(0, -10) },
}

function Paths.pave(
	island: Ground.Island,
	parent: Instance,
	from: Vector2,
	to: Vector2,
	width: number
)
	local start = Ground.at(island, from.X, 0.14, from.Y)
	local finish = Ground.at(island, to.X, 0.14, to.Y)
	local frame = CFrame.lookAt(start:Lerp(finish, 0.5), finish)
	local distance = (finish - start).Magnitude
	local stone = island.stone:Lerp(Build.bone, 0.28)
	local paving = Build.part(
		parent,
		"Processional Paving",
		Vector3.new(width, 0.48, distance + 1.1),
		frame * CFrame.new(0, -0.24, 0),
		Enum.Material.Cobblestone,
		stone,
		true
	)
	paving.CastShadow = false
	paving:SetAttribute("MapWalkway", true)
	for _, side in { -1, 1 } do
		local edge = Build.part(
			parent,
			"Path Inset",
			Vector3.new(0.24, 0.07, distance),
			frame * CFrame.new(side * (width / 2 - 0.56), 0.04, 0),
			Enum.Material.Neon,
			island.accent:Lerp(stone, 0.39)
		)
		edge.Transparency = 0.22
	end
end

function Paths.interior(island: Ground.Island, id: string)
	local points = interiors[id]
	if not points then
		return
	end
	local parent =
		Build.model(island.geometry, "Processional Route", Enum.ModelStreamingMode.Persistent)
	local previous = POINT(0, island.radius - 4)
	for _, nextPoint in points do
		Paths.pave(island, parent, previous, nextPoint, 11)
		previous = nextPoint
	end
	if id == "astral_field" then
		Paths.pave(island, parent, POINT(0, 70), POINT(14, 62), 7)
	elseif id == "rune_sanctum" then
		for _, side in { -1, 1 } do
			Paths.pave(island, parent, POINT(0, 35), POINT(side * 26, 22), 7)
			Paths.pave(island, parent, POINT(0, 49), POINT(side * 30, 48), 7)
		end
	end
end

function Paths.treeSpurs(island: Ground.Island, parent: Instance, treeId: string)
	for _, destination in treeSpurs[treeId] do
		Paths.pave(island, parent, POINT(-11, destination.Y), destination, 6)
	end
	if treeId == "galaxy" or treeId == "constellation" then
		local landing = if treeId == "galaxy" then 73 else 68
		Paths.pave(island, parent, POINT(0, 92), POINT(-23, 88), 7)
		Paths.pave(island, parent, POINT(-23, 88), POINT(-36, landing), 7)
	end
end

return Paths
