--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)
local Types = require(ReplicatedStorage.Shared.Types)
local StatNames = require(script.Parent.StatNames)
local CollectionIndex = require(script.Parent.CollectionIndex)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)

local StatsView = {}
type StatValue = number | Types.BigNum | boolean | string
type Row = { name: string, value: (Types.DerivedStats) -> StatValue }

local rows: { Row } = {
	{
		name = "Essence Tier",
		value = function(s)
			return Theme.tier(s.essenceTier).name
		end,
	},
	{
		name = "Essence per Pickup",
		value = function(s)
			return s.essenceValue
		end,
	},
	{
		name = "Essence per Spawn",
		value = function(s)
			return s.spawnAmount
		end,
	},
	{
		name = "Spawn Interval",
		value = function(s)
			return BigNum.format(s.spawnInterval) .. " s"
		end,
	},
	{
		name = "Field Capacity",
		value = function(s)
			return s.fieldCapacity
		end,
	},
	{
		name = "Collect Range",
		value = function(s)
			return BigNum.format(s.collectRange) .. " studs"
		end,
	},
	{
		name = "Walk Speed",
		value = function(s)
			return BigNum.format(s.walkSpeed) .. " studs/s"
		end,
	},
	{
		name = "Magnet Interval",
		value = function(s)
			return if s.magnetInterval then BigNum.format(s.magnetInterval) .. " s" else "Locked"
		end,
	},
	{
		name = "Ascension Reward",
		value = function(s)
			return BigNum.format(s.shardGain) .. " Shards"
		end,
	},
	{
		name = "Can Ascend",
		value = function(s)
			return s.canAscend
		end,
	},
	{
		name = "Ascension Requirement",
		value = function(s)
			return BigNum.format(s.ascendRequirement) .. " Essence"
		end,
	},
	{
		name = "Transcendence Reward",
		value = function(s)
			return BigNum.format(s.aetherGain) .. " Aether"
		end,
	},
	{
		name = "Can Transcend",
		value = function(s)
			return s.canTranscend
		end,
	},
	{
		name = "Energy per Second",
		value = function(s)
			return s.energyPerSecond
		end,
	},
	{
		name = "Rune Open Interval",
		value = function(s)
			return BigNum.format(s.runeInterval) .. " s"
		end,
	},
	{
		name = "Runes per Open",
		value = function(s)
			return s.runeBulk
		end,
	},
	{
		name = "Rune Luck",
		value = function(s)
			return "×" .. BigNum.format(s.runeLuck)
		end,
	},
	{
		name = "Rune Dust Multiplier",
		value = function(s)
			return "×" .. BigNum.format(s.runeDustMult)
		end,
	},
	{
		name = "Title Luck",
		value = function(s)
			return "×" .. BigNum.format(s.titleLuck)
		end,
	},
	{
		name = "Title Roll Cooldown",
		value = function(s)
			return BigNum.format(s.titleRollCooldown) .. " s"
		end,
	},
	{
		name = "Keep Spawn Upgrades",
		value = function(s)
			return s.keepSpawnUpgrades
		end,
	},
	{
		name = "Keep Essence Upgrades",
		value = function(s)
			return s.keepEssenceUpgrades
		end,
	},
	{
		name = "Auto Ascend Unlocked",
		value = function(s)
			return s.autoAscendUnlocked
		end,
	},
}

local multiplierIds: { Types.StatId } = {}
for id in StatNames do
	if id ~= "titleIndex" and id ~= "runeIndex" then
		table.insert(multiplierIds, id :: Types.StatId)
	end
end
table.sort(multiplierIds, function(a, b)
	return StatNames[a] < StatNames[b]
end)

local function append(
	scroll: ScrollingFrame,
	name: string,
	order: number,
	breakdown: boolean
): TextLabel
	local accent = if breakdown then Theme.currencies.energy.color else Theme.muted
	local plate = Gui.frame(scroll, name, UDim2.new(1, -10, 0, 40))
	plate.BackgroundColor3 = Theme.surface:Lerp(accent, if order % 2 == 0 then 0.13 else 0.06)
	Gui.corner(plate, 9)
	plate.LayoutOrder = order
	Gui.left(
		Gui.text(plate, name, UDim2.fromScale(0.51, 0.82), UDim2.fromScale(0.04, 0.08), 18, true)
	)
	local value =
		Gui.text(plate, "", UDim2.fromScale(0.42, 0.82), UDim2.fromScale(0.54, 0.08), 17, true)
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextColor3 = Theme.readable(accent)
	return value
end

local function format(value: StatValue): string
	if type(value) == "string" then
		return value
	end
	if type(value) == "boolean" then
		return if value then "Yes" else "No"
	end
	return BigNum.format(value)
end

function StatsView.new(parent: Frame): (Types.ClientState) -> ()
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	Gui.padding(scroll, 8, 8)
	Gui.list(scroll, 8)
	local values: { TextLabel } = {}
	for index, row in rows do
		values[index] = append(scroll, row.name, index, false)
	end
	local section = Gui.left(
		Gui.text(
			scroll,
			"MULTIPLIER BREAKDOWN",
			UDim2.new(1, 0, 0, 37),
			UDim2.fromScale(0, 0),
			22,
			true
		)
	)
	section.LayoutOrder = #rows + 1
	section.TextColor3 = Theme.currencies.energy.color

	local titleIndex = append(scroll, "Title Index", #rows + 2, true)
	local runeIndex = append(scroll, "Rune Index", #rows + 3, true)
	titleIndex.Size = UDim2.fromScale(0.53, 0.82)
	titleIndex.Position = UDim2.fromScale(0.43, 0.08)
	runeIndex.Size = titleIndex.Size
	runeIndex.Position = titleIndex.Position

	local breakdowns: { Row } = {}
	for index, id in multiplierIds do
		local row: Row = {
			name = StatNames[id],
			value = function(stats)
				local amount = stats.multipliers[id :: Types.StatId]
				if
					id == "autoAscend"
					or id == "keepSpawnUpgrades"
					or id == "keepEssenceUpgrades"
				then
					return amount ~= nil and amount > 0
				elseif
					id == "spawnAmount"
					or id == "fieldCapacity"
					or id == "collectRange"
					or id == "walkSpeed"
					or id == "magnetLevel"
					or id == "runeBulk"
					or id == "starCapacity"
					or id == "siphonRange"
					or id == "auraPower"
				then
					return BigNum.format(amount or 0)
				end
				return "×" .. BigNum.format(amount or 1)
			end,
		}
		breakdowns[index] = row
		values[#rows + index] = append(scroll, row.name, #rows + index + 3, true)
	end
	return function(state)
		titleIndex.Text = CollectionIndex.detail(state, "titles")
		runeIndex.Text = CollectionIndex.detail(state, "runes")
		for index, row in rows do
			values[index].Text = format(row.value(state.stats))
		end
		for index, row in breakdowns do
			values[#rows + index].Text = format(row.value(state.stats))
		end
	end
end

return StatsView
