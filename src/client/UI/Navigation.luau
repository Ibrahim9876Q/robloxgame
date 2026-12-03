--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Types = require(ReplicatedStorage.Shared.Types)
local Theme = require(script.Parent.Theme)

export type PageId =
	"upgrades"
	| "runes"
	| "titles"
	| "classes"
	| "galaxy"
	| "teleport"
	| "stats"
	| "settings"
export type Page = { id: PageId, title: string, accent: Color3, zone: Types.ZoneId? }

local pages: { Page } = {
	{ id = "upgrades", title = "UPGRADES", accent = Theme.currencies.shards.color },
	{
		id = "runes",
		title = "RUNES",
		accent = Theme.zones.rune_sanctum.accent,
	},
	{
		id = "titles",
		title = "TITLES",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
	},
	{ id = "classes", title = "CLASSES", accent = Theme.rare },
	{
		id = "galaxy",
		title = "GALAXY",
		accent = Theme.zones.starfall_isle.accent,
		zone = "starfall_isle",
	},
	{ id = "teleport", title = "TELEPORT", accent = Color3.fromRGB(91, 169, 255) },
	{ id = "stats", title = "STATS", accent = Theme.currencies.energy.color },
	{ id = "settings", title = "SETTINGS", accent = Theme.currencies.aether.color },
}
local byId: { [PageId]: Page } = {}
for _, page in pages do
	byId[page.id] = page
end

return {
	pages = pages,
	byId = byId,
	open = Signal.new() :: Signal.Signal<PageId>,
}
