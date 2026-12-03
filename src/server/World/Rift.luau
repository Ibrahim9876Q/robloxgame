--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)

local Rift = {}

local function fissure(
	parent: Instance,
	start: Vector3,
	heading: number,
	sections: number,
	accent: Color3,
	rng: Random
)
	local cursor = start
	for index = 1, sections do
		heading += rng:NextNumber(-0.65, 0.65)
		local step = rng:NextNumber(2.15, 5.4)
		local offset = Vector3.new(math.cos(heading) * step, 0, math.sin(heading) * step)
		local tip = cursor + offset
		Build.stroke(
			parent,
			"Fracture Seam",
			cursor,
			tip,
			0.85,
			0.1,
			Enum.Material.Basalt,
			Build.black
		)
		local rise = Vector3.new(0, 0.064, 0)
		Build.stroke(
			parent,
			"Void Light",
			cursor + rise,
			tip + rise,
			0.25,
			0.055,
			Enum.Material.Neon,
			accent
		)
		if index % 2 == 0 then
			local split = heading + rng:NextNumber(0.66, 1.3)
			Build.stroke(
				parent,
				"Branching Fracture",
				tip + rise,
				tip + rise + Vector3.new(math.cos(split), 0, math.sin(split)) * 2.7,
				0.15,
				0.05,
				Enum.Material.Neon,
				accent
			)
		end
		cursor = tip
	end
end

function Rift.build(ctx: Build.Context)
	local parent = Build.folder(ctx.geometry, "The Rift")
	local accent = Build.zone("rift").accent
	local center = Vector3.new(0, 0, -360)
	local rng = Random.new(918)
	Build.region(ctx, "rift", Vector3.new(0, 17, -353), Vector3.new(110, 96, 158))
	Masonry.path(parent, Vector3.new(0, 0.08, -328), Vector3.new(0, 0.08, -359), 17)
	Masonry.path(parent, Vector3.new(11, 0.08, -360), Vector3.new(80, 0.08, -360), 21)
	Masonry.deck(
		parent,
		"Astral Gate Pier",
		Vector3.new(63, 0.03, -360),
		38,
		23.8,
		2.9,
		Enum.Material.Basalt,
		Build.black
	)
	Masonry.circle(parent, Vector3.new(0, 0.13, -361), 12, accent)

	Masonry.board(ctx, parent, "Transcend", Vector3.new(-25, 0.31, -373), center, accent)
	Masonry.board(ctx, parent, "TranscendUpgrades", Vector3.new(25, 0.31, -373), center, accent)
	Masonry.deck(
		parent,
		"Transcendence Terrace",
		Vector3.new(0, 0.29, -376),
		60,
		16,
		0.55,
		Enum.Material.Slate,
		Build.charcoal
	)
	local arch = CFrame.lookAt(Vector3.new(0, 0.3, -385), center)
	Props.arch(parent, arch, 12.6, 11, 3, accent)

	for index = 1, 12 do
		local side = if index % 2 == 0 then -1 else 1
		local base = Vector3.new(side * rng:NextNumber(23, 45), 0, rng:NextNumber(-401, -335))
		if math.abs(base.Z + 360) > 13 then
			Props.rock(parent, base, rng:NextNumber(1.35, 2.7), rng)
			Props.shard(
				parent,
				base,
				rng:NextNumber(4.5, 11),
				rng:NextNumber(0.85, 1.55),
				CFrame.Angles(
					rng:NextNumber(-0.4, 0.4),
					rng:NextNumber(0, 2 * math.pi),
					rng:NextNumber(-0.5, 0.5)
				),
				Enum.Material.Slate,
				Build.ash
			)
		end
	end

	fissure(parent, Vector3.new(-43, 0.15, -346), -0.43, 7, accent, rng)
	fissure(parent, Vector3.new(45, 0.15, -340), -2.74, 6, accent, rng)
	fissure(parent, Vector3.new(-37, 0.15, -393), -0.28, 8, accent, rng)
	fissure(parent, Vector3.new(39, 0.15, -396), -2.93, 7, accent, rng)
	for _, side in { -1, 1 } do
		Props.lantern(parent, Vector3.new(side * 17, 0.04, -341), accent, true)
		Props.lantern(parent, Vector3.new(side * 27, 0.04, -387), accent, true)
		Props.fence(parent, Vector3.new(side * 45, 0.03, -387), Vector3.new(side * 38, 0.03, -406))
	end
end

return Rift
