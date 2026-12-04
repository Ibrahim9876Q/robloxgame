--!strict
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)

local Announcement = {}

function Announcement.new(
	parent: Frame,
	style: (boolean | "title")?
): (string, string, Color3, boolean) -> ()
	local active: Frame? = nil
	local zoneBanner = style == true
	local titleBanner = style == "title"
	local compact = zoneBanner or titleBanner
	local restY = if titleBanner then 0.13 elseif zoneBanner then 0.74 else 0.38
	return function(title, detail, accent, reduced)
		if active then
			active:Destroy()
		end
		local group = Gui.frame(
			parent,
			"Announcement",
			if titleBanner
				then UDim2.new(0.88, 0, 0.15, 12)
				elseif zoneBanner then UDim2.fromScale(0.52, 0.16)
				else UDim2.fromScale(0.88, 0.25),
			UDim2.fromScale(0.5, if reduced then restY else restY + 0.052)
		)
		group.AnchorPoint = Vector2.new(0.5, 0.5)
		local limit = Instance.new("UISizeConstraint")
		limit.MaxSize = if titleBanner
			then Vector2.new(560, 106)
			elseif zoneBanner then Vector2.new(510, 100)
			else Vector2.new(680, 190)
		limit.Parent = group
		active = group

		local panel = Gui.slab(
			group,
			"Banner",
			UDim2.fromScale(0.98, 0.93),
			UDim2.fromScale(0.01, 0.025),
			accent
		)
		local bar =
			Gui.frame(panel, "Accent", UDim2.new(0.92, 0, 0, 3), UDim2.fromScale(0.04, 0.09))
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		bar.BackgroundTransparency = 0
		Gui.corner(bar, 2)
		Gui.gradient(bar, accent, Theme.text, 0)
		local header = Gui.text(
			panel,
			title,
			UDim2.fromScale(0.94, 0.52),
			UDim2.fromScale(0.03, 0.19),
			if compact then 32 else 56,
			true
		)
		header.TextColor3 = Theme.readable(accent)
		local description = Gui.text(
			panel,
			detail,
			UDim2.fromScale(0.94, 0.24),
			UDim2.fromScale(0.03, 0.69),
			if compact then 18 else 23
		)
		description.TextColor3 = if zoneBanner then Theme.readable(accent) else Theme.text
		local scope = Scope.new(group)
		local appear: Tween? = nil
		local vanish: Tween? = nil
		if not reduced then
			appear = Theme.tween(group, Theme.soft, { Position = UDim2.fromScale(0.5, restY) })
		end

		local timer: thread? = nil
		timer = task.delay(if titleBanner then 4 else 2.25, function()
			timer = nil
			if reduced or Theme.reduced() then
				group:Destroy()
				return
			end
			local size = Gui.scale(group)
			local exit = Theme.tween(size, Theme.quick, { Scale = 0.92 })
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
