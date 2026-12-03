--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)

local Routes = {}

function Routes.sign(ctx: Build.Context, id: Build.ZoneId, frame: CFrame)
	local gate = Build.model(ctx.gates, id, Enum.ModelStreamingMode.Atomic)
	gate:SetAttribute("ZoneId", id)
	gate:SetAttribute("Floor", Build.zone(id).floor)
	Build.part(
		gate,
		"Sign",
		Vector3.new(24, 10, 0.44),
		frame * CFrame.new(0, 5.1, 0),
		Enum.Material.Slate,
		Build.black
	)
end

function Routes.connect(
	ctx: Build.Context,
	floorGeometry: Instance,
	origin: Vector3,
	plazaRadius: number,
	island: Ground.Island,
	id: Build.ZoneId,
	floorTint: Color3
)
	local parent = Build.model(floorGeometry, id .. " Bridge", Enum.ModelStreamingMode.Persistent)
	local center = island.frame.Position
	local direction = island.frame.LookVector
	local start = origin + direction * (plazaRadius - 4)
	local finish = center - direction * (island.radius - 6)
	local deck = CFrame.lookAt(start:Lerp(finish, 0.5), finish)
	local length = (finish - start).Magnitude
	local width = 20
	local route = Build.part(
		parent,
		"Bridge Deck",
		Vector3.new(width, 2.1, length),
		deck * CFrame.new(0, -1.05, 0),
		Enum.Material.Slate,
		Build.slate,
		true
	)
	route:SetAttribute("MapWalkway", true)
	Build.part(
		parent,
		"Bridge Keel",
		Vector3.new(12, 3.1, length - 4),
		deck * CFrame.new(0, -2.8, 0),
		Enum.Material.Metal,
		Build.black
	)
	for _, side in { -1, 1 } do
		for _, y in { 0.055, -2.05 } do
			Build.part(
				parent,
				"Navigation Strip",
				Vector3.new(0.3, 0.12, length),
				deck * CFrame.new(side * 9.35, y, 0),
				Enum.Material.Neon,
				floorTint
			)
		end
	end
	local joints = math.max(2, math.floor(length / 36))
	for index = 1, joints - 1 do
		local z = length * (index / joints - 0.5)
		Build.part(
			parent,
			"Deck Seam",
			Vector3.new(17, 0.04, 0.16),
			deck * CFrame.new(0, 0.025, z),
			Enum.Material.Metal,
			Build.charcoal
		)
		if index % 2 == 1 then
			for _, side in { -1, 1 } do
				Build.part(
					parent,
					"Path Marker",
					Vector3.new(0.95, 0.08, 1.65),
					deck * CFrame.new(side * 7.9, 0.065, z),
					Enum.Material.Neon,
					island.accent
				)
			end
		end
	end
	for _, side in { -1, 1 } do
		Props.lantern(parent, Ground.at(island, side * 14, 0, island.radius - 8), floorTint, false)
	end

	local signSide = if id == "astral_field" then -24 else 24
	local foot =
		Ground.at(island, signSide, 0, island.radius - (if id == "rune_sanctum" then 8 else 15))
	local target = Ground.at(island, 0, 0, island.radius + 14)
	Routes.sign(ctx, id, CFrame.lookAt(foot, target))
end

return Routes
