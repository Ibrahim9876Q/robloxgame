--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local RuneSanctum = require(script.Parent.RuneSanctum)

local AstralField = {}

function AstralField.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local field =
		Build.model(island.geometry, "Astral Field Plot", Enum.ModelStreamingMode.Persistent)
	field:SetAttribute("Floor", 3)
	Masonry.field(ctx, field, "astral_field", Ground.at(island, 0, 0.18, -21), 76, island.accent)
	Build.info(
		ctx,
		"astral_field",
		Ground.at(island, -45, 0, 28),
		Ground.at(island, -11, 0, 43),
		island.accent
	)
	RuneSanctum.altar(ctx, island, "ancient", Vector2.new(14, 38), Vector2.new(14, 69), -1)
end

return AstralField
