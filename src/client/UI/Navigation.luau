--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Shared.Util.Signal)
local Types = require(ReplicatedStorage.Shared.Types)
local Theme = require(script.Parent.Theme)

export type PageId = "upgrades" | "runes" | "titles" | "stats" | "settings"
export type Page = { id: PageId, title: string, icon: string, accent: Color3, zone: Types.ZoneId? }

local pages: { Page } = {
	{ id = "upgrades", title = "UPGRADES", icon = "⬆", accent = Theme.currencies.shards.color },
	{
		id = "runes",
		title = "RUNES",
		icon = "◈",
		accent = Theme.zones.rune_sanctum.accent,
		zone = "rune_sanctum",
	},
	{
		id = "titles",
		title = "TITLES",
		icon = "✦",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
	},
	{ id = "stats", title = "STATS", icon = "▥", accent = Theme.currencies.energy.color },
	{ id = "settings", title = "SETTINGS", icon = "⚙", accent = Theme.muted },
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
