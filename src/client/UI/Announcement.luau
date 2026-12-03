--!strict
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)

local Announcement = {}

function Announcement.new(parent: Frame): (string, string, Color3, boolean) -> ()
	local active: CanvasGroup? = nil
	return function(title, detail, accent, reduced)
		if active then
			active:Destroy()
		end
		local group = Instance.new("CanvasGroup")
		group.Name = "Announcement"
		group.AnchorPoint = Vector2.new(0.5, 0.5)
		group.Position = UDim2.fromScale(0.5, if reduced then 0.38 else 0.43)
		group.Size = UDim2.fromScale(0.88, 0.25)
		group.BackgroundTransparency = 1
		group.GroupTransparency = if reduced then 0 else 1
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = Vector2.new(680, 190)
		limit.Parent = group
		group.Parent = parent
		active = group

		local panel = Gui.slab(
			group,
			"Banner",
			UDim2.fromScale(0.98, 0.93),
			UDim2.fromScale(0.01, 0.025),
			accent
		)
		local bar =
			Gui.frame(panel, "Accent", UDim2.fromScale(0.62, 0.022), UDim2.fromScale(0.19, 0.11))
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		Gui.corner(bar, 5)
		Gui.gradient(bar, accent, Theme.text, 0)
		local header = Gui.text(
			panel,
			title,
			UDim2.fromScale(0.94, 0.52),
			UDim2.fromScale(0.03, 0.19),
			56,
			true
		)
		header.TextColor3 = Theme.readable(accent)
		Gui.text(panel, detail, UDim2.fromScale(0.94, 0.22), UDim2.fromScale(0.03, 0.70), 23)
		local scope = Scope.new(group)
		local appear: Tween? = nil
		local vanish: Tween? = nil
		if not reduced then
			appear = Theme.tween(
				group,
				Theme.soft,
				{ GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.38) }
			)
		end

		local timer: thread? = nil
		timer = task.delay(2.25, function()
			timer = nil
			local exit = Theme.tween(group, Theme.soft, { GroupTransparency = 1 })
			vanish = exit
			scope.add(exit.Completed:Once(function()
				group:Destroy()
			end))
		end)
		scope.onDestroy(function()
			if active == group then
				active = nil
			end
			if timer then
				task.cancel(timer)
			end
			if appear then
				appear:Cancel()
			end
			if vanish then
				vanish:Cancel()
			end
		end)
	end
end

return Announcement
