--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local TwilightField = {}

function TwilightField.build(ctx: Build.Context)
	local parent = Build.folder(ctx.geometry, "Twilight Field")
	local center = Vector3.new(0, 0, 190)
	local accent = Build.zone("twilight_field").accent
	local purple = Color3.fromRGB(174, 98, 246)
	local rng = Random.new(1146)
	Build.region(ctx, "twilight_field", Vector3.new(0, 24, 191), Vector3.new(128, 74, 118))
	Masonry.field(ctx, parent, "twilight_field", center, 70, accent)
	Build.ring(
		parent,
		"Dusk Inlay",
		center + Vector3.new(0, 0.07, 0),
		7.3,
		12,
		0.25,
		0.09,
		Enum.Material.Neon,
		purple
	)

	for _, side in { -1, 1 } do
		Props.fence(parent, Vector3.new(side * 46, 0.04, 160), Vector3.new(side * 46, 0.04, 220))
		for _, z in { 153, 176, 203, 226 } do
			local x = side * rng:NextNumber(42, 48)
			Props.lantern(
				parent,
				Vector3.new(x, 0, z),
				if z % 2 == 0 then accent else purple,
				z == 153 or z == 226
			)
			local patch = Vector3.new(x + side * 5, 0, z + 4)
			Props.rock(parent, patch, rng:NextNumber(0.95, 2.4), rng)
			Props.crystalTree(parent, patch + Vector3.new(1, 0, 0), rng:NextNumber(12, 20), rng)
		end
		Props.pier(
			parent,
			CFrame.new(side * 20, 0, 230) * CFrame.Angles(0, side * 0.18, 0),
			7.6,
			2.05,
			true
		)
	end

	local arch = CFrame.lookAt(Vector3.new(0, 0, 234), Vector3.new(0, 0, 190))
	Props.arch(parent, arch, 10, 7, 2.4, purple)
	Build.ring(
		parent,
		"Dusk Dais",
		Vector3.new(0, 0.12, 235),
		10,
		8,
		0.25,
		0.12,
		Enum.Material.Metal,
		Build.ash
	)
	Build.disc(
		parent,
		"Dusk Reliquary",
		Vector3.new(0, 0.23, 238),
		3,
		0.46,
		Enum.Material.Basalt,
		Build.black
	)
	for index = 1, 5 do
		local spin = index * math.pi / 2.5
		local shard = Vector3.new(math.cos(spin) * 2, 0.4, 238 + math.sin(spin) * 2)
		Props.shard(
			parent,
			shard,
			rng:NextNumber(2.4, 6.3),
			0.62,
			CFrame.Angles(0.23, spin, 0.27),
			Enum.Material.Neon,
			if index % 2 == 0 then purple else accent
		)
	end
end

return TwilightField
