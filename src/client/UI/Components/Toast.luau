--!strict
-- HUD text and panel treatment from refs 01 and 16. No dedicated toast
-- frame in the capture. At 1080p rows ~300×57 px with 9 px gaps, 3 px
-- corners, RGB (12,10,14) at 30% transparency and a 1.5 px accent rim.
-- 16–18 px white italic copy, 1.75 px outline, ~26 px glyph.
local Gui = require(script.Parent.Gui)
local Theme = require(script.Parent.Parent.Theme)
local Scope = require(script.Parent.Parent.Scope)
local Kit = require(script.Parent.Parent.Kit)
local Glyphs = require(script.Parent.Parent.Kit.Glyphs)

export type Kind = "info" | "success" | "error" | "rare"
local Toast = {}

function Toast.stack(parent: Frame): (string, Kind, Color3?, boolean?) -> ()
	local list = Gui.list(parent, 0)
	list.Padding = UDim.new(0.032, 0)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local visible: { Frame } = {}
	local order = 0
	return function(text, kind, color, reduced)
		if #visible >= 4 then
			local oldest = table.remove(visible, 1)
			if oldest then
				oldest:Destroy()
			end
		end
		order += 1
		local row = Gui.frame(parent, "Toast", UDim2.fromScale(1, 0.20))
		row.LayoutOrder = -order
		local layer = Instance.new("CanvasGroup")
		layer.BackgroundTransparency = 1
		layer.Size = UDim2.fromScale(1, 1)
		layer.GroupTransparency = if reduced then 0 else 1
		layer.Position = UDim2.fromScale(if reduced then 0 else 0.22, 0)
		layer.Parent = row
		local tint = color or Kit.colors[kind] or Kit.colors.info
		local plaque = Kit.panel(layer, {
			size = UDim2.fromScale(0.984, 0.90),
			position = UDim2.fromScale(0.009, 0.05),
			border = tint,
		})
		Glyphs.draw(plaque, kind, UDim2.fromScale(0.115, 0.65), UDim2.fromScale(0.028, 0.175), tint)
		local label = Kit.text(plaque, text, {
			size = UDim2.fromScale(0.81, 0.82),
			position = UDim2.fromScale(0.155, 0.09),
			textSize = 18,
			align = Enum.TextXAlignment.Left,
			stroke = 1.75,
		})
		label.TextWrapped = true
		if kind ~= "rare" then
			label.FontFace = Kit.font("Bold")
		end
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
			if reduced or Theme.reduced() then
				row:Destroy()
				return
			end
			local exit = Theme.tween(
				layer,
				Theme.soft,
				{ GroupTransparency = 1, Position = UDim2.fromScale(0.22, 0) }
			)
			motion = exit
			scope.add(exit.Completed:Once(function(playback)
				if playback == Enum.PlaybackState.Completed then
					row:Destroy()
				end
			end))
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
