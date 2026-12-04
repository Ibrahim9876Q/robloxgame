--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)

local ClassStyle = {}
local classes: { [string]: Types.ClassDef } = {}
for _, class in Config.Classes do
	classes[class.id] = class
end

ClassStyle.motifs = table.freeze({
	wanderer = "essence",
	demon = "cometShards",
	arcanist = "runes",
	celestial = "galaxy",
	prism = "shards",
	solar = "solarFlux",
	abyssal = "voidMatter",
} :: { [Types.ClassId]: string })

function ClassStyle.get(id: unknown): Types.ClassDef
	return (if typeof(id) == "string" then classes[id] else nil) or Config.Classes[1]
end

return ClassStyle
