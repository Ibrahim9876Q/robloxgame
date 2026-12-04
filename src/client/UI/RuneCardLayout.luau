--!strict
local RuneCardLayout = {}

function RuneCardLayout.fit(width: number, height: number, count: number)
	local gap = if width >= 520 then 8 else 5
	local columns =
		math.max(1, math.min(count, if width >= 520 then 4 elseif width >= 375 then 3 else 2))
	local rows =
		math.max(1, math.min(math.ceil(count / columns), math.floor((height + gap) / (140 + gap))))
	local cellWidth = math.floor((width - (columns - 1) * gap) / columns)
	local cellHeight = math.floor((height - (rows - 1) * gap) / rows)
	return {
		columns = columns,
		pageSize = columns * rows,
		pages = math.max(1, math.ceil(count / (columns * rows))),
		width = math.max(1, cellWidth),
		height = math.max(1, cellHeight),
		gap = gap,
	}
end

return RuneCardLayout
