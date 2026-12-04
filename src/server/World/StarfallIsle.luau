--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Props = require(script.Parent.Props)

local Starfall = {}

function Starfall.build(ctx: Build.Context, world: Folder, island: Ground.Island)
	local parent = island.geometry
	local field = Ground.at(island, -46, 0.055, -42)
	Build.part(
		parent,
		"Starfall Paving",
		Vector3.new(64, 0.5, 47),
		island.frame * CFrame.new(-46, -0.195, -42),
		Enum.Material.Concrete,
		Color3.fromRGB(154, 143, 131),
		true
	)
	Ground.field(ctx, island, "star_field", field, Vector2.new(64, 47))
	for _, x in { -77, -15 } do
		Build.stroke(
			parent,
			"Star Field Guide",
			Ground.at(island, x, 0.09, -64),
			Ground.at(island, x, 0.09, -19),
			0.22,
			0.08,
			Enum.Material.Neon,
			island.accent
		)
	end
	local dais = Ground.at(island, -43, 0.22, 8)
	Build.disc(
		parent,
		"Galaxy Dais",
		dais - Vector3.yAxis * 0.28,
		22,
		0.56,
		Enum.Material.Sandstone,
		Color3.fromRGB(164, 145, 119),
		true
	)
	Ground.activityRing(island, "Outer Galaxy Ring", dais, 21.25)
	Build.ring(
		parent,
		"Galaxy Dial",
		dais + Vector3.yAxis * 0.09,
		16.8,
		12,
		0.25,
		0.12,
		Enum.Material.Neon,
		Color3.fromRGB(180, 159, 255),
		math.pi / 12
	)
	for index = 0, 11 do
		local angle = index * math.pi / 6
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local plane = dais + Vector3.yAxis * 0.09
		Build.stroke(
			parent,
			"Galaxy Hour Mark",
			plane + radial * 18.05,
			plane + radial * 20.7,
			0.33,
			0.085,
			Enum.Material.Neon,
			island.accent
		)
	end
	for _, x in { -61, -25 } do
		local base = Ground.at(island, x, 0.22, 8)
		local foot = CFrame.lookAt(base, Vector3.new(dais.X, base.Y, dais.Z))
		Props.pier(parent, foot, 4.1, 1.65)
		Props.shard(
			parent,
			base + Vector3.yAxis * 4.2,
			3.8,
			1.1,
			foot.Rotation,
			Enum.Material.Neon,
			island.accent
		)
	end
	local feed = Ground.pad(ctx, island, "GalaxyFeed", dais, 8, island.accent)
	local galaxy = Build.model(world, "Galaxy", Enum.ModelStreamingMode.Persistent)
	local coreCenter = feed.Position + Vector3.yAxis * 14.1
	local core =
		Build.anchor(galaxy, "Core", Vector3.one, CFrame.new(coreCenter) * island.frame.Rotation)
	Build.pointLight(core, island.accent, 24, 0.8)
	Build.placeBoard(ctx.boards, "Galaxy", island.accent)

	for _, z in { -60, -30, 37 } do
		local base = Ground.at(island, -83, 0, z)
		Ground.crystal(
			island,
			base,
			9 + math.abs(z) * 0.2,
			2.85,
			island.frame.Rotation * CFrame.Angles(-0.21, z, 0.16)
		)
	end
end

return Starfall
