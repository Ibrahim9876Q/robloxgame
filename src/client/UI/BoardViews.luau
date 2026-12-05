--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local UI = script.Parent
local Theme = require(UI.Theme)
local Icons = require(UI.Icons)
local UpgradeBoards = require(UI.UpgradeBoards)
local UpgradeView = require(UI.UpgradeView)
local TitlesView = require(UI.TitlesView)
local PrestigeView = require(UI.PrestigeView)
local AscensionView = require(UI.AscensionView)
local RebirthView = require(UI.RebirthView)
local Gui = require(UI.Components.Gui)
local Button = require(UI.Components.Button)
local GalaxyView = require(UI.GalaxyView)
local VoidFeedView = require(UI.VoidFeedView)
local Navigation = require(UI.Navigation)
local RarityView = require(UI.RarityView)
local CollectionIndex = require(UI.CollectionIndex)

type Render = (Types.ClientState) -> ()
export type BoardSpec = {
	name: string,
	accent: Color3,
	build: (Frame) -> Render,
	zone: Types.ZoneId?,
	unlocked: ((Types.ClientState) -> boolean)?,
	unlockHint: string?,
	static: boolean?,
	live: boolean?,
}

local specs: { [string]: BoardSpec } = {
	Rarities = {
		name = "RARITIES",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
		build = RarityView.new,
		static = true,
	},
	Galaxy = {
		name = "GALAXY CORE",
		accent = Theme.zones.starfall_isle.accent,
		zone = "starfall_isle",
		build = function(body)
			return GalaxyView.new(body, true)
		end,
		live = true,
	},
	VoidFeed = {
		name = "VOID FEED",
		accent = Theme.zones.void_singularity.accent,
		zone = "void_singularity",
		build = VoidFeedView.new,
		live = true,
	},
	Classes = {
		name = "AURA CLASSES",
		accent = Theme.rare,
		build = function(body)
			Icons.new(
				body,
				"classes",
				UDim2.fromScale(0.21, 0.48),
				UDim2.fromScale(0.395, 0.005),
				Theme.rare
			)
			Gui.text(
				body,
				"Change your aura style and gain a passive bonus.",
				UDim2.fromScale(0.90, 0.16),
				UDim2.fromScale(0.05, 0.46),
				26
			)
			Button.new(
				body,
				"VIEW CLASSES",
				UDim2.fromScale(0.54, 0.26),
				UDim2.fromScale(0.23, 0.68),
				Theme.rare,
				function()
					Navigation.open:Fire("classes")
				end,
				28
			)
			return function() end
		end,
	},
	Ascend = {
		name = "ASCENSION",
		accent = Theme.currencies.shards.color,
		build = function(body)
			return AscensionView.new(body, true)
		end,
	},
	Rebirth = {
		name = "REBIRTH",
		accent = Config.Rebirth.accent,
		build = function(body)
			return RebirthView.new(body, true)
		end,
	},
	Transcend = {
		name = "TRANSCENDENCE",
		accent = Theme.currencies.aether.color,
		zone = "rift",
		build = PrestigeView.new,
	},
	Titles = {
		name = "TITLE SHRINE",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
		live = true,
		build = function(body)
			return TitlesView.new(body, true)
		end,
	},
	RuneIndex = {
		name = "RUNE INDEX",
		accent = Theme.zones.rune_sanctum.accent,
		zone = "rune_sanctum",
		build = function(body)
			local bonus = Gui.text(
				body,
				"",
				UDim2.fromScale(0.94, 0.26),
				UDim2.fromScale(0.03, 0.14),
				52,
				true
			)
			Button.new(
				body,
				"OPEN RUNES",
				UDim2.fromScale(0.64, 0.23),
				UDim2.fromScale(0.18, 0.56),
				Theme.zones.rune_sanctum.accent,
				function()
					Navigation.open:Fire("runes")
				end,
				42
			)
			return function(state)
				bonus.Text = CollectionIndex.detail(state, "runes")
			end
		end,
	},
}

for _, board in UpgradeBoards.list do
	local accent = UpgradeBoards.accent(board)
	specs[board.anchor] = {
		name = string.upper(board.name),
		accent = accent,
		zone = board.zone,
		unlocked = function(state)
			return UpgradeBoards.unlocked(board, state)
		end,
		unlockHint = if board.id == "ascension"
			then "Rebirth once to unlock"
			elseif board.id == "transcend" then "Transcend once to unlock"
			else nil,
		build = function(body)
			return UpgradeView.new(body, board.id, true)
		end,
	}
end

specs.TwilightEssenceUpgrades = specs.EssenceUpgrades

return specs
