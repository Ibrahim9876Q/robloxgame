--!strict

local Build = require(script.Parent.Build)
local Ground = require(script.Parent.CosmosGround)
local Masonry = require(script.Parent.Masonry)

local TwilightField = {}

function TwilightField.build(ctx: Build.Context, _world: Folder, island: Ground.Island)
	local field =
		Build.model(island.geometry, "Twilight Field Plot", Enum.ModelStreamingMode.Persistent)
	field:SetAttribute("Floor", 2)
	Masonry.field(ctx, field, "twilight_field", Ground.at(island, 0, 0.18, -8), 82, island.accent)
	Build.info(ctx, "twilight_field", island.accent)
end

return TwilightField
