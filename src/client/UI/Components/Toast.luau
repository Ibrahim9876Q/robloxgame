--!strict
local Gui = require(script.Parent.Gui)
local Theme = require(script.Parent.Parent.Theme)
local Scope = require(script.Parent.Parent.Scope)

export type Kind = "info" | "success" | "error" | "rare"
type Style = { accent: Color3, glyph: string }
local styles: { [string]: Style } = {
	info = { accent = Theme.currencies.shards.color, glyph = "i" },
	success = { accent = Theme.success, glyph = "✓" },
	error = { accent = Theme.error, glyph = "!" },
	rare = { accent = Theme.rare, glyph = "✦" },
}

local Toast = {}

function Toast.stack(parent: Frame): (string, Kind, Color3?, boolean?) -> ()
	local list = Gui.list(parent, 9)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local visible: { Frame } = {}
	local order = 0

	local function remove(row: Frame)
		local index = table.find(visible, row)
		if index then
			table.remove(visible, index)
		end
		row:Destroy()
	end

	return function(text, kind, color, reduced)
		if #visible >= 4 then
			remove(visible[1])
		end
		order += 1
		local row = Gui.frame(parent, "Toast", UDim2.new(1, 0, 0, 62))
		row.LayoutOrder = -order
		local layer = Instance.new("CanvasGroup")
		layer.BackgroundTransparency = 1
		layer.Size = UDim2.fromScale(1, 1)
		layer.GroupTransparency = if reduced then 0 else 1
		layer.Position = UDim2.fromScale(if reduced then 0 else 0.1, 0)
		layer.Parent = row
		local style = styles[kind] or styles.info
		local tint = color or style.accent
		local plaque = Gui.slab(
			layer,
			"Message",
			UDim2.fromScale(0.985, 0.91),
			UDim2.fromScale(0.005, 0.015),
			tint
		)
		local icon = Gui.text(
			plaque,
			style.glyph,
			UDim2.fromScale(0.12, 0.8),
			UDim2.fromScale(0.025, 0.10),
			27,
			true
		)
		icon.TextColor3 = Theme.readable(tint)
		Gui.left(
			Gui.text(
				plaque,
				text,
				UDim2.fromScale(0.80, 0.85),
				UDim2.fromScale(0.155, 0.075),
				16,
				kind == "rare"
			)
		)
		table.insert(visible, row)
		local scope = Scope.new(row)
		local motion: Tween? = nil
		local timer: thread? = nil
		if not reduced then
			motion = Theme.tween(
				layer,
				Theme.soft,
				{ GroupTransparency = 0, Position = UDim2.fromScale(0, 0) }
			)
		end

		timer = task.delay(if kind == "rare" then 4.9 else 3.3, function()
			timer = nil
			if reduced then
				remove(row)
			else
				local exit = Theme.tween(
					layer,
					Theme.soft,
					{ GroupTransparency = 1, Position = UDim2.fromScale(0.08, 0) }
				)
				motion = exit
				scope.add(exit.Completed:Once(function()
					remove(row)
				end))
			end
		end)
		scope.onDestroy(function()
			if motion then
				motion:Cancel()
			end
			if timer then
				task.cancel(timer)
			end
			local index = table.find(visible, row)
			if index then
				table.remove(visible, index)
			end
		end)
	end
end

return Toast
