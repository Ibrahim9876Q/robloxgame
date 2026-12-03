--!strict
local Shop = require(script.Parent.Config.Shop)

export type History = { [string]: number }
type Entry = { id: string, grantedAt: number }

local ReceiptHistory = {}

function ReceiptHistory.migrate(value: unknown): History
	local history: History = {}
	if type(value) == "table" then
		for id, grantedAt in value :: { [unknown]: unknown } do
			if type(id) == "string" and id ~= "" then
				if grantedAt == true then
					-- Legacy grants have no known timestamp and sort before dated receipts.
					history[id] = 0
				elseif
					type(grantedAt) == "number"
					and grantedAt >= 0
					and grantedAt <= 2 ^ 53 - 1
					and grantedAt == math.floor(grantedAt)
				then
					history[id] = grantedAt
				end
			end
		end
	end
	return history
end

function ReceiptHistory.prune(history: History, confirmed: History, waiting: { [string]: number }?)
	local count = 0
	for _ in history do
		count += 1
	end
	local excess = count - Shop.RECEIPT_HISTORY_LIMIT
	if excess <= 0 then
		return
	end
	local candidates: { Entry } = {}
	for id, grantedAt in history do
		if confirmed[id] == grantedAt and not (waiting and waiting[id]) then
			table.insert(candidates, { id = id, grantedAt = grantedAt })
		end
	end
	table.sort(candidates, function(a, b)
		return if a.grantedAt == b.grantedAt then a.id < b.id else a.grantedAt < b.grantedAt
	end)
	for index = 1, math.min(excess, #candidates) do
		history[candidates[index].id] = nil
	end
end

return ReceiptHistory
