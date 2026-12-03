--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local UI = script.Parent
local Theme = require(UI.Theme)
local Icons = require(UI.Icons)
local UpgradeBoards = require(UI.UpgradeBoards)
local UpgradeView = require(UI.UpgradeView)
local TitlesView = require(UI.TitlesView)
local PrestigeView = require(UI.PrestigeView)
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
	summary: string | ((Types.ClientState) -> string),
	build: (Frame) -> Render,
	zone: Types.ZoneId?,
	static: boolean?,
	live: boolean?,
}

local specs: { [string]: BoardSpec } = {
	Rarities = {
		name = "RARITIES",
		summary = "Compare title ranks",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
		build = RarityView.new,
		static = true,
	},
	Galaxy = {
		name = "GALAXY CORE",
		summary = "Feed Stardust to level up",
		accent = Theme.zones.starfall_isle.accent,
		zone = "starfall_isle",
		build = function(body)
			return GalaxyView.new(body, true)
		end,
		live = true,
	},
	VoidFeed = {
		name = "VOID FEED",
		summary = "Convert currency into Void Matter",
		accent = Theme.zones.void_singularity.accent,
		zone = "void_singularity",
		build = VoidFeedView.new,
		live = true,
	},
	Classes = {
		name = "AURA CLASSES",
		summary = "Choose an aura and passive bonus",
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
		summary = function(state)
			if state.stats.canAscend then
				return "Ascension ready"
			end
			return BigNum.format(state.data.essenceThisAscension)
				.. " / "
				.. BigNum.format(state.stats.ascendRequirement)
				.. " Essence"
		end,
		accent = Theme.currencies.shards.color,
		build = function(body)
			return PrestigeView.new(body, false)
		end,
	},
	Transcend = {
		name = "TRANSCENDENCE",
		summary = function(state)
			return if state.stats.canTranscend
				then "Transcendence ready"
				else "Approach to see progress"
		end,
		accent = Theme.currencies.aether.color,
		zone = "rift",
		build = function(body)
			return PrestigeView.new(body, true)
		end,
	},
	Titles = {
		name = "TITLE SHRINE",
		summary = "Roll for titles and auras",
		accent = Theme.zones.aura_shrine.accent,
		zone = "aura_shrine",
		live = true,
		build = function(body)
			return TitlesView.new(body, true)
		end,
	},
	RuneIndex = {
		name = "RUNE INDEX",
		summary = "View your rune collection",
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

local function lockedText(board: UpgradeBoards.Board): string
	if board.id == "ascension" then
		return "ASCEND TO UNLOCK"
	end
	if board.id == "transcend" then
		return "TRANSCEND TO UNLOCK"
	end
	if board.zone then
		return "UNLOCK " .. string.upper(Theme.zones[board.zone].name)
	end
	return "LOCKED"
end

for _, board in UpgradeBoards.list do
	local accent = UpgradeBoards.accent(board)
	specs[board.anchor] = {
		name = string.upper(board.name),
		accent = accent,
		summary = function(state)
			return if UpgradeBoards.unlocked(board, state)
				then "Spend " .. Theme.currencies[board.currency].name .. " on upgrades"
				else lockedText(board)
		end,
		build = function(body)
			local cards = Gui.frame(body, "Cards", UDim2.fromScale(1, 1))
			cards.Visible = false
			local draw = UpgradeView.new(cards, board.id, true)
			local locked = Gui.text(
				body,
				lockedText(board),
				UDim2.fromScale(0.88, 0.4),
				UDim2.fromScale(0.06, 0.29),
				58,
				true
			)
			locked.TextColor3 = Theme.readable(accent)
			return function(state)
				local enabled = UpgradeBoards.unlocked(board, state)
				cards.Visible = enabled
				locked.Visible = not enabled
				if enabled then
					draw(state)
				end
			end
		end,
	}
end

return specs
