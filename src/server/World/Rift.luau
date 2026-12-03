--!strict

local Build = require(script.Parent.Build)
local Masonry = require(script.Parent.Masonry)
local Props = require(script.Parent.Props)
local RiftScenery = require(script.Parent.RiftScenery)
local RiftVortex = require(script.Parent.RiftVortex)

local Rift = {}

function Rift.build(ctx: Build.Context, atmosphere: Model)
	local parent = Build.folder(ctx.geometry, "The Rift")
	local accent = Build.zone("rift").accent
	local center = Vector3.new(0, 0, -360)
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
	for _, side in { -1, 1 } do
		Props.lantern(parent, Vector3.new(side * 17, 0.04, -351), accent, true)
		Props.lantern(parent, Vector3.new(side * 27, 0.04, -387), accent, true)
		Props.fence(parent, Vector3.new(side * 45, 0.03, -387), Vector3.new(side * 38, 0.03, -406))
	end

	RiftScenery.build(parent, atmosphere, accent)
	RiftVortex.build(parent, atmosphere, accent)
end

return Rift
