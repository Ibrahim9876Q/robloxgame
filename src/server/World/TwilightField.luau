--!strict

local Build = require(script.Parent.Build)
local Mountain = require(script.Parent.FloorTwoLayout)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)
local RuneSanctum = require(script.Parent.RuneSanctum)

local TwilightField = {}

function TwilightField.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local field =
		Build.model(island.geometry, "Twilight Field Plot", Enum.ModelStreamingMode.Persistent)
	field:SetAttribute("Floor", 2)
	Masonry.field(ctx, field, "twilight_field", Ground.at(island, 0, 0.18, -8), 82)
	Build.info(ctx, "twilight_field", island.accent)
	Masonry.board(ctx, island.geometry, "TwilightEssenceUpgrades", island.accent)
	RuneSanctum.altar(ctx, island, "prime", Mountain.prime, Mountain.primeEntry)
end

return TwilightField
