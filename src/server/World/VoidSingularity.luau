--!strict

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)

local Void = {}
local ULTRAVIOLET = Color3.fromRGB(189, 142, 255)

local function accretion(island: Ground.Island, anchor: Part)
	local orbit = Build.model(island.geometry, "Accretion Disc", Enum.ModelStreamingMode.Atomic)
	local tilt = anchor.CFrame * CFrame.Angles(0.17, 0, -0.31)
	local pivot = Build.anchor(orbit, "Pivot", Vector3.one, tilt)
	orbit.PrimaryPart = pivot
	orbit:SetAttribute("OrbitCenter", pivot.Position)
	orbit:SetAttribute("OrbitAxis", tilt.UpVector)
	for band, radius in { 12.6, 15.1, 18.25 } do
		for index = 0, 23 do
			local angle = index * math.pi / 12 + band * 0.22
			local nextAngle = angle + math.pi / 12
			local from = tilt:PointToWorldSpace(
				Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			)
			local to = tilt:PointToWorldSpace(
				Vector3.new(math.cos(nextAngle) * radius, 0, math.sin(nextAngle) * radius)
			)
			local width = (4 - band) * 0.69 + 0.37 * math.cos(index * 0.74 + band)
			local stroke = Build.stroke(
				orbit,
				"Accretion Filament",
				from,
				to,
				width,
				0.32,
				Enum.Material.Neon,
				island.accent:Lerp(ULTRAVIOLET, 0.33 + 0.24 * math.sin(index + band))
			)
			stroke.Transparency = if band == 3 then 0.37 else 0.05
		end
	end
	CollectionService:AddTag(orbit, "FxAccretion")
end

function Void.build(ctx: Build.Context, world: Folder, island: Ground.Island)
	local parent = island.geometry
	local deck = Ground.at(island, -46, 0.25, -22)
	Build.disc(
		parent,
		"Singularity Platform",
		deck - Vector3.yAxis * 0.26,
		31,
		0.52,
		Enum.Material.Marble,
		Color3.fromRGB(112, 98, 135),
		true
	)
	Ground.activityRing(island, "Singularity Containment Line", deck, 30.4)
	Build.ring(
		parent,
		"Event Horizon Etching",
		deck + Vector3.yAxis * 0.06,
		16.1,
		20,
		0.43,
		0.1,
		Enum.Material.Neon,
		island.accent
	)
	for index = 0, 13 do
		local angle = (index + 0.5) * math.pi / 7
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local plane = deck + Vector3.yAxis * 0.075
		Build.stroke(
			parent,
			"Containment Circuit",
			plane + radial * 20.25,
			plane + radial * 29.55,
			0.24,
			0.08,
			Enum.Material.Neon,
			ULTRAVIOLET
		).Transparency =
			0.35
	end
	local void = Build.model(world, "Void", Enum.ModelStreamingMode.Persistent)
	local anchor =
		Build.anchor(void, "Singularity", Vector3.one, island.frame * CFrame.new(-46, 15.25, -22))
	Ground.ball(
		parent,
		"Event Horizon",
		Vector3.one * 21,
		CFrame.new(anchor.Position),
		Enum.Material.SmoothPlastic,
		Color3.fromRGB(5, 3, 13)
	)
	accretion(island, anchor)
	Build.pointLight(anchor, island.accent, 27, 1.8)
	Ground.pad(ctx, island, "VoidFeed", Ground.at(island, -42, 0.25, 2), 8.3, ULTRAVIOLET)
	Masonry.board(
		ctx,
		parent,
		"VoidFeed",
		Ground.at(island, -66, 0.2, 24),
		Ground.at(island, -39, 0, 11),
		island.accent
	)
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
