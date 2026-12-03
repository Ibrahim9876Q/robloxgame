--!strict
local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)

local TreeLinks = {}
export type Link = { render: (boolean, boolean, boolean) -> () }

local function strip(
	parent: Instance,
	name: string,
	size: Vector3,
	frame: CFrame,
	color: Color3
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Parent = parent
	return part
end

function TreeLinks.new(
	parent: Instance,
	from: Vector3,
	to: Vector3,
	accent: Color3,
	phase: number
): Link
	local midpoint = from:Lerp(to, 0.5)
	local direction = CFrame.lookAt(midpoint, to)
	local base = strip(
		parent,
		"Branch",
		Vector3.new(0.28, 0.07, (to - from).Magnitude),
		direction,
		Theme.line
	)
	base.Transparency = 1
	local source = CFrame.new(from) * direction.Rotation
	local target = CFrame.new(to) * direction.Rotation
	local spark =
		strip(base, "Signal", Vector3.new(0.38, 0.10, 2.6), source, Theme.readable(accent))
	spark.Transparency = 1
	local previousActive = false
	local tween: Tween? = nil

	local function render(owned: boolean, visible: boolean, motion: boolean)
		base.Transparency = if visible then (if owned then 0.23 else 0.62) else 1
		base.Color = if owned then accent else Theme.line
		local active = owned and visible and motion
		if previousActive == active then
			return
		end
		previousActive = active
		if tween then
			tween:Cancel()
		end
		spark.Transparency = if active then 0.10 else 1
		if active then
			spark.CFrame = source
			tween = Theme.tween(
				spark,
				TweenInfo.new(
					1.1,
					Enum.EasingStyle.Linear,
					Enum.EasingDirection.InOut,
					-1,
					false,
					phase
				),
				{ CFrame = target }
			)
		end
	end
	Scope.new(base).onDestroy(function()
		if tween then
			tween:Cancel()
		end
	end)
	return { render = render }
end

return TreeLinks
