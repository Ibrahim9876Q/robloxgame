--!strict
local Gui = require(script.Parent.Gui)
local Theme = require(script.Parent.Parent.Theme)
local Scope = require(script.Parent.Parent.Scope)
local Icons = require(script.Parent.Parent.Icons)

export type Kind = "info" | "success" | "error" | "rare"
type Style = { accent: Color3 }
local styles: { [string]: Style } = {
	info = { accent = Theme.currencies.shards.color },
	success = { accent = Theme.success },
	error = { accent = Theme.error },
	rare = { accent = Theme.rare },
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
		local plaque = Gui.tintedSlab(
			layer,
			"Message",
			UDim2.fromScale(0.985, 0.91),
			UDim2.fromScale(0.005, 0.015),
			tint,
			kind == "rare"
		)
		local stripe =
			Gui.frame(plaque, "Accent", UDim2.fromScale(0.015, 0.59), UDim2.fromScale(0.016, 0.205))
		stripe.BackgroundColor3 = tint
		Gui.corner(stripe, 5)
		Icons.new(
			plaque,
			kind,
			UDim2.fromScale(0.12, 0.73),
			UDim2.fromScale(0.028, 0.135),
			Theme.readable(tint)
		)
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
