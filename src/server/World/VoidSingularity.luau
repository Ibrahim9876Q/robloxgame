--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Visuals = require(script.Parent.PropVisuals)

local Void = {}
local ULTRAVIOLET = Color3.fromRGB(189, 142, 255)

local function accretion(island: Ground.Island, anchor: Part)
	local orbit = Build.model(island.geometry, "Accretion Disc", Enum.ModelStreamingMode.Atomic)
	local tilt = anchor.CFrame * CFrame.Angles(0.17, 0, -0.31)
	local pivot = Build.anchor(orbit, "Pivot", Vector3.one, tilt)
	orbit.PrimaryPart = pivot
	orbit:SetAttribute("OrbitCenter", pivot.Position)
	orbit:SetAttribute("OrbitAxis", tilt.UpVector)
	Visuals.place(orbit, "void_horizon_inlay", tilt, {
		name = "Accretion Filaments",
		color = island.accent:Lerp(ULTRAVIOLET, 0.36),
		material = Enum.Material.Neon,
		transparency = 0.13,
		floorWide = true,
		fallbackShape = "None",
	})
	CollectionService:AddTag(orbit, "FxAccretion")
end

function Void.build(ctx: Build.Context, world: Folder, island: Ground.Island)
	local parent = island.geometry
	local deck = Ground.at(island, -46, 0.25, -22)
	local platform = Build.disc(
		parent,
		"Singularity Platform",
		deck - Vector3.yAxis * 0.26,
		31,
		0.52,
		Enum.Material.Marble,
		Color3.fromRGB(112, 98, 135),
		true
	)
	local frame = CFrame.new(deck) * island.frame.Rotation
	Visuals.walkSurface(platform, "void_platform", frame)
	Visuals.place(parent, "void_platform_inlay", frame, {
		name = "Singularity Containment Inlay",
		color = ULTRAVIOLET,
		material = Enum.Material.Neon,
		floorWide = true,
		fallbackShape = "None",
	})
	local void = Build.model(world, "Void", Enum.ModelStreamingMode.Persistent)
	local anchor =
		Build.anchor(void, "Singularity", Vector3.one, island.frame * CFrame.new(-46, 15.25, -22))
	Visuals.place(parent, "void_horizon", CFrame.new(anchor.Position), {
		name = "Event Horizon",
		floorWide = true,
		fallbackShape = "None",
	})
	accretion(island, anchor)
	Build.pointLight(anchor, island.accent, 27, 1.8)
	Ground.pad(ctx, island, "VoidFeed", Ground.at(island, -42, 0.25, 2), 8.3, ULTRAVIOLET)
	Build.placeBoard(ctx.boards, "VoidFeed", island.accent)
	for index = 1, 5 do
		local z = -67 + index * 11.8
		Ground.crystal(
			island,
			Ground.at(island, -87 + math.abs(z) * 0.15, 0, z),
			7 + index * 2.1,
			3.9,
			island.frame.Rotation * CFrame.Angles(-0.12, index, 0.32)
		)
	end
end

return Void
