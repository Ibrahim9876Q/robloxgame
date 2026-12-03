--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)

local CollectionIndex = {}
local titleIds: { string } = {}
local runeIds: { string } = {}
for _, title in Config.Titles do
	table.insert(titleIds, title.id)
end
for _, rune in Config.Runes do
	table.insert(runeIds, rune.id)
end

function CollectionIndex.detail(state: Types.ClientState, kind: "titles" | "runes"): string
	local definitions: { string }
	local collection: { [string]: number }
	local multiplier: Types.StatId
	if kind == "titles" then
		definitions = titleIds
		collection = state.data.titles
		multiplier = "titleIndex"
	else
		definitions = runeIds
		collection = state.data.runes
		multiplier = "runeIndex"
	end

	local unique = 0
	for _, id in definitions do
		if (collection[id] or 0) > 0 then
			unique += 1
		end
	end
	return BigNum.format(unique)
		.. "/"
		.. BigNum.format(#definitions)
		.. " unique  •  ×"
		.. BigNum.format(state.stats.multipliers[multiplier] or 1)
		.. " Essence"
end

return CollectionIndex
