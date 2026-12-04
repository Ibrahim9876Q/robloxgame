--!strict
local Config = require(script.Parent.Config)
local Types = require(script.Parent.Types)

local TitleRanks = {}
local titles = table.clone(Config.Titles)
table.sort(titles, function(a, b)
	return if a.chance == b.chance then a.order < b.order else a.chance < b.chance
end)

local ranks: { [string]: number } = {}
for rank, title in titles do
	ranks[title.id] = rank
end

function TitleRanks.rank(titleId: string): number
	return ranks[titleId] or 0
end

function TitleRanks.at(rank: number): Types.TitleDef?
	return titles[rank]
end

function TitleRanks.find(titleId: string): Types.TitleDef?
	local rank = ranks[titleId]
	return if rank then titles[rank] else nil
end

function TitleRanks.bestOwned(owned: { [string]: number }): number
	for rank = #titles, 1, -1 do
		if (owned[titles[rank].id] or 0) > 0 then
			return rank
		end
	end
	return 0
end

return TitleRanks
