--!strict
local Gui = require(script.Parent.Gui)
local Theme = require(script.Parent.Parent.Theme)
local Scope = require(script.Parent.Parent.Scope)

local Ring = {}
local SEGMENTS = 20

function Ring.new(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	accent: Color3
): (number, number) -> ()
	local root = Gui.frame(parent, "CooldownRing", size, position)
	Gui.square(root)
	local segments: { Frame } = {}
	for index = 1, SEGMENTS do
		local angle = 2 * math.pi * (index - 1) / SEGMENTS
		local mark = Gui.frame(
			root,
			"Segment",
			UDim2.fromScale(0.049, 0.13),
			UDim2.fromScale(0.5 + 0.43 * math.sin(angle), 0.5 - 0.43 * math.cos(angle))
		)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Rotation = math.deg(angle)
		mark.BackgroundColor3 = accent
		mark.BackgroundTransparency = 0
		Gui.corner(mark, 2)
		table.insert(segments, mark)
	end
	local clock = Instance.new("NumberValue")
	clock.Value = 1
	clock.Parent = root
	local activeSegments = SEGMENTS
	local tween: Tween? = nil
	local lastEnd = 0

	local scope = Scope.new(root)
	scope.add(clock.Changed:Connect(function(progress)
		local active = math.floor(progress * SEGMENTS + 1e-6)
		if active == activeSegments then
			return
		end
		for index = math.min(active, activeSegments) + 1, math.max(active, activeSegments) do
			segments[index].BackgroundTransparency = if index <= active then 0 else 0.84
		end
		activeSegments = active
	end))
	scope.onDestroy(function()
		if tween then
			tween:Cancel()
		end
	end)
	return function(startedAt, endsAt)
		if endsAt == lastEnd then
			return
		end
		lastEnd = endsAt
		if tween then
			tween:Cancel()
		end
		local remain = endsAt - os.clock()
		if remain <= 0 or endsAt <= startedAt then
			clock.Value = 1
		else
			clock.Value = math.clamp(1 - remain / (endsAt - startedAt), 0, 1)
			tween =
				Theme.tween(clock, TweenInfo.new(remain, Enum.EasingStyle.Linear), { Value = 1 })
		end
	end
end

return Ring
