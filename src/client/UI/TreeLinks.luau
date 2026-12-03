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
	local length = (to - from).Magnitude
	local base = strip(parent, "Branch", Vector3.new(1.26, 0.21, length), direction, accent)
	base.Transparency = 1
	local rail = strip(
		base,
		"Light Rail",
		Vector3.new(0.49, 0.13, length),
		direction * CFrame.new(0, 0.14, 0),
		Theme.readable(accent)
	)
	rail.Transparency = 1
	local source = CFrame.new(from) * direction.Rotation * CFrame.new(0, 0.19, 0)
	local target = CFrame.new(to) * direction.Rotation * CFrame.new(0, 0.19, 0)
	local spark =
		strip(base, "Flow", Vector3.new(0.75, 0.13, 4.2), source, accent:Lerp(Theme.text, 0.76))
	spark.Transparency = 1
	local dim = accent:Lerp(Theme.ink, 0.39)
	local previousActive = false
	local tween: Tween? = nil

	local function render(owned: boolean, visible: boolean, motion: boolean)
		base.Transparency = if visible then 0 else 1
		base.Color = if owned then accent else dim
		rail.Transparency = if visible then (if owned then 0 else 0.22) else 1
		rail.Color = if owned then accent:Lerp(Theme.text, 0.63) else accent:Lerp(Theme.ink, 0.16)
		local active = visible and motion
		spark.Transparency = if active then (if owned then 0 else 0.36) else 1
		if previousActive == active then
			return
		end
		previousActive = active
		if tween then
			tween:Cancel()
		end
		if active then
			spark.CFrame = source
			tween = Theme.tween(
				spark,
				TweenInfo.new(
					length / 19,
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
