--!strict
-- Ref 03 and phase 9 HUD: the left-to-right color sequence uses glossy
-- pink, blue, orange, yellow and purple, ending in silver teal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(script.Parent.Kit)

export type PageId =
	"shop"
	| "runes"
	| "titles"
	| "stats"
	| "tree"
	| "classes"
	| "teleport"
	| "settings"
	| "upgrades"
	| "galaxy"
	| "rebirth"
export type Page = {
	id: PageId,
	title: string,
	accent: Color3,
	caption: string?,
	zone: Types.ZoneId?,
}

local pages: { Page } = {
	{ id = "shop", title = "Shop", accent = Kit.colors.shop, caption = "SHOP" },
	{ id = "runes", title = "Runes", accent = Kit.colors.runes, caption = "RUNES" },
	{ id = "titles", title = "Titles", accent = Kit.colors.titles, caption = "TITLES" },
	{ id = "stats", title = "Stats", accent = Kit.colors.stats, caption = "STATS" },
	{ id = "tree", title = "Skill Tree", accent = Kit.colors.tree, caption = "TREE" },
	{ id = "classes", title = "Classes", accent = Kit.colors.classes, caption = "CLASSES" },
	{ id = "teleport", title = "Teleport", accent = Kit.colors.teleport, caption = "TELEPORT" },
	{ id = "settings", title = "Settings", accent = Kit.colors.settings, caption = "SETTINGS" },
}
local byId: { [PageId]: Page } = {
	upgrades = { id = "upgrades", title = "Upgrades", accent = Kit.colors.upgrades },
	galaxy = { id = "galaxy", title = "Galaxy", accent = Kit.colors.galaxy, zone = "starfall_isle" },
	rebirth = { id = "rebirth", title = "Rebirth", accent = Config.Rebirth.accent },
}
for _, page in pages do
	byId[page.id] = page
end

return {
	pages = pages,
	byId = byId,
	open = Signal.new() :: Signal.Signal<PageId>,
	changed = Signal.new() :: Signal.Signal<PageId?>,
}
