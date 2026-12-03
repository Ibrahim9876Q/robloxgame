--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local RuneSanctum = {}

local function glyph(parent: Instance, face: CFrame, accent: Color3, variant: number)
	local base = face.Position
	Build.stroke(
		parent,
		"Rune Stem",
		base - Vector3.yAxis * 1.55,
		base + Vector3.yAxis * 1.55,
		0.14,
		0.17,
		Enum.Material.Neon,
		accent
	)
	for _, side in { -1, 1 } do
		local level = if (variant + side) % 3 == 0 then -0.68 else 0.42
		local tail = face * CFrame.new(side * 0.85, level - 0.64, 0)
		local crest = face * CFrame.new(0, level + 0.67, 0)
		Build.stroke(
			parent,
			"Rune Stroke",
			tail.Position,
			crest.Position,
			0.16,
			0.14,
			Enum.Material.Neon,
			accent
		)
		local notch = face * CFrame.new(side * 0.6, level - 1.06, 0)
		Build.stroke(
			parent,
			"Rune Notch",
			tail.Position,
			notch.Position,
			0.16,
			0.14,
			Enum.Material.Neon,
			accent
		)
	end
end

function RuneSanctum.build(ctx: Build.Context)
	local parent = Build.folder(ctx.geometry, "Rune Sanctum")
	local accent = Build.zone("rune_sanctum").accent
	local center = Vector3.new(0, 0.13, -180)
	local rng = Random.new(3210)
	Build.region(ctx, "rune_sanctum", Vector3.new(0, 28, -183), Vector3.new(132, 82, 110))

	Masonry.circle(parent, center, 14, accent)
	Build.pad(ctx, "RuneAltar", center + Vector3.new(0, 0.06, 0), 14)
	Build.ring(
		parent,
		"Sanctum Concentric Inlay",
		center,
		18.8,
		24,
		0.21,
		0.08,
		Enum.Material.Metal,
		Build.ash
	)
	Masonry.path(parent, Vector3.new(0, 0.08, -146), Vector3.new(0, 0.08, -164), 14)
	Masonry.path(parent, Vector3.new(0, 0.08, -196), Vector3.new(0, 0.08, -219), 14)

	for index = 0, 11 do
		local angle = (index + 0.5) * math.pi / 6
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = center + radial * 24
		local height = rng:NextNumber(6.2, 12.5)
		local width = rng:NextNumber(2.75, 3.45)
		local frame = CFrame.lookAt(base, center) * CFrame.Angles(0, 0, rng:NextNumber(-0.17, 0.17))
		Props.pier(parent, frame, height, width, true)
		local tablet = frame * CFrame.new(0, height * 0.56, -width / 2 - 0.06)
		Build.part(
			parent,
			"Rune Recess",
			Vector3.new(2.13, 4.15, 0.12),
			tablet,
			Enum.Material.Basalt,
			Build.black
		)
		glyph(parent, tablet * CFrame.new(0, 0, -0.13), accent, index)
		if index % 3 == 0 then
			Props.lantern(parent, base + radial * 3.6, accent, true)
		end
	end

	Build.board(ctx, "RuneUpgrades", Vector3.new(-26, 0.28, -208), center, accent)
	Build.board(ctx, "RuneIndex", Vector3.new(26, 0.28, -208), center, accent)
	for _, side in { -1, 1 } do
		Masonry.deck(
			parent,
			"Archive Terrace",
			Vector3.new(side * 26, 0.28, -209),
			19,
			11,
			0.45,
			Enum.Material.Basalt,
			Build.charcoal
		)
		Props.arch(
			parent,
			CFrame.new(side * 42, 0, -180) * CFrame.Angles(0, side * math.pi / 2, 0),
			5.1,
			5.9,
			1.3
		)
		for _, z in { -148, -165, -196, -220 } do
			local spot = Vector3.new(side * rng:NextNumber(39, 52), 0, z)
			Props.crystalTree(parent, spot, rng:NextNumber(11, 19), rng)
			Props.rock(parent, spot + Vector3.new(3, 0, -2), 1.35, rng)
		end
	end
end

return RuneSanctum
