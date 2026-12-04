--!strict
local RuneGainBatch = {}

export type Gain = { id: string?, amount: number, rarity: number }

function RuneGainBatch.add(pending: { [string]: Gain }, id: string, amount: number, rarity: number)
	if amount <= 0 or amount ~= amount or amount == math.huge then
		return
	end
	local gain = pending[id]
	if gain then
		gain.amount = math.min(gain.amount + amount, 1.7976931348623157e308)
	else
		pending[id] = { id = id, amount = amount, rarity = rarity }
	end
end

function RuneGainBatch.take(pending: { [string]: Gain }, limit: number): { Gain }
	local gains: { Gain } = {}
	for _, gain in pending do
		table.insert(gains, gain)
	end
	table.clear(pending)
	table.sort(gains, function(a, b)
		if a.rarity == b.rarity then
			return (a.id or "") < (b.id or "")
		end
		return a.rarity > b.rarity
	end)
	if #gains > limit then
		local overflow = 0
		for index = #gains, limit, -1 do
			overflow = math.min(overflow + gains[index].amount, 1.7976931348623157e308)
			table.remove(gains, index)
		end
		gains[limit] = { id = nil, amount = overflow, rarity = 0 }
	end
	return gains
end

return RuneGainBatch
