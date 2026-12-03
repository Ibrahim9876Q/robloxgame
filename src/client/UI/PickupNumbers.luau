--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)

local PickupNumbers = {}
local MERGE_WINDOW = 0.095
local RISE = TweenInfo.new(0.84, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.31, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.52)
local LANES = {
	Vector2.new(-62, 0),
	Vector2.new(62, -2),
	Vector2.new(-37, -29),
	Vector2.new(45, 27),
	Vector2.new(56, -36),
	Vector2.new(-55, 29),
	Vector2.new(-11, -58),
}

type Pickup = { root: Frame, lane: number }

local function project(player: Player, size: Vector2): Vector2
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local target = character and character:FindFirstChild("HumanoidRootPart")
	if camera and target and target:IsA("BasePart") then
		local point, visible = camera:WorldToScreenPoint(target.Position + Vector3.new(0, 3.15, 0))
		if visible and point.Z > 0 then
			return Vector2.new(point.X, point.Y)
		end
	end
	return Vector2.new(size.X * 0.5, size.Y * 0.63)
end

function PickupNumbers.new(parent: Frame, player: Player, scope: Scope.Scope): (Types.BigNum) -> ()
	local overlay = Gui.frame(parent, "PickupNumbers", UDim2.fromScale(1, 1))
	local active: { Pickup } = {}
	local occupied: { [number]: boolean } = {}
	local pending = BigNum.zero()
	local timer: thread? = nil
	local nextLane = 1

	local function clear()
		if timer then
			task.cancel(timer)
		end
		timer = nil
		pending = BigNum.zero()
		nextLane = 1
		local snapshot = table.clone(active)
		table.clear(active)
		table.clear(occupied)
		for _, pickup in snapshot do
			pickup.root:Destroy()
		end
	end

	local function flush()
		timer = nil
		local gain = pending
		pending = BigNum.zero()
		if BigNum.isZero(gain) or not overlay.Parent then
			return
		end

		local state = StateController.get()
		local reduced = state and state.data.settings.reducedEffects
		local max = if reduced then 4 else #LANES
		while #active >= max do
			local oldest = table.remove(active, 1)
			if oldest then
				occupied[oldest.lane] = nil
				oldest.root:Destroy()
			end
		end

		while occupied[nextLane] do
			nextLane = nextLane % #LANES + 1
		end
		local lane = nextLane
		occupied[lane] = true
		nextLane = nextLane % #LANES + 1
		local view = overlay.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then
			view = if Workspace.CurrentCamera
				then Workspace.CurrentCamera.ViewportSize
				else Vector2.new(480, 320)
		end
		local scale = math.clamp(math.min(view.X / 480, view.Y / 480), 0.66, 1.15)
		local center = project(player, view) + LANES[lane] * scale
		local horizontalMargin = math.min(84 * scale, view.X * 0.32)
		local verticalMargin = math.min(88 * scale, view.Y * 0.42)
		local x = math.clamp(
			center.X,
			horizontalMargin,
			math.max(horizontalMargin, view.X - horizontalMargin)
		)
		local y =
			math.clamp(center.Y, verticalMargin, math.max(verticalMargin, view.Y - 38 * scale))
		local labelWidth = math.min(204 * scale, math.max(124, view.X * 0.52))
		local number = Gui.frame(
			overlay,
			"Pickup",
			UDim2.fromOffset(labelWidth, 47 * scale),
			UDim2.fromOffset(x, y)
		)
		number.AnchorPoint = Vector2.new(0.5, 0.5)
		local text = Gui.text(
			number,
			"+" .. BigNum.format(gain),
			UDim2.fromScale(1, 1),
			UDim2.fromScale(0, 0),
			math.round(39 * scale),
			true
		)
		text.TextWrapped = false
		text.TextStrokeTransparency = 1
		local tier = Theme.tier(if state then state.stats.essenceTier else 1)
		text.TextColor3 = Theme.readable(tier.color)
		local outline = Instance.new("UIStroke")
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		outline.Color = Theme.ink
		outline.Thickness = 3 * scale
		outline.Parent = text

		local pickup = { root = number, lane = lane }
		table.insert(active, pickup)
		local lifetime = Scope.new(number)
		local offset = if reduced then 16 else 56
		local motion =
			Theme.tween(number, RISE, { Position = UDim2.fromOffset(x, y - offset * scale) })
		local fade = Theme.tween(text, FADE, { TextTransparency = 1 })
		local fadeOutline = Theme.tween(outline, FADE, { Transparency = 1 })
		local pop: Tween? = nil
		if not reduced then
			local zoom = Gui.scale(text)
			zoom.Scale = 0.76
			pop = Theme.tween(zoom, Theme.pop, { Scale = 1 })
		end
		lifetime.add(fade.Completed:Once(function()
			number:Destroy()
		end))
		lifetime.onDestroy(function()
			motion:Cancel()
			fade:Cancel()
			fadeOutline:Cancel()
			if pop then
				pop:Cancel()
			end
			local index = table.find(active, pickup)
			if index then
				table.remove(active, index)
				occupied[lane] = nil
			end
		end)
	end

	scope.add(player.CharacterRemoving:Connect(clear))
	scope.onDestroy(clear)
	return function(value)
		pending = BigNum.add(pending, value)
		if not timer then
			timer = task.delay(MERGE_WINDOW, flush)
		end
	end
end

return PickupNumbers
