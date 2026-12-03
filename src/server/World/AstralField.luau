--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local RuneSanctum = require(script.Parent.RuneSanctum)

local AstralField = {}

function AstralField.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local field = Build.folder(ctx.geometry, "Astral Field Plot")
	field:SetAttribute("Floor", 3)
	Masonry.field(ctx, field, "astral_field", Ground.at(island, 0, 0.18, -21), 76, island.accent)
	Build.info(
		ctx,
		"astral_field",
		Ground.at(island, -31, 0, 31),
		Ground.at(island, -11, 0, 43),
		island.accent
	)
	RuneSanctum.altar(ctx, island, "ancient", 14, 40, 39)
end

return AstralField
