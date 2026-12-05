--!strict
local UserInputService = game:GetService("UserInputService")
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

local Camera = {}
local DRAG_DISTANCE = 7
local FOCUS = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

export type Controls = {
	isTap: (InputObject) -> boolean,
	focus: (Vector2) -> (),
	zoom: (number) -> (),
	reset: () -> (),
}

type Options = {
	initialFocus: Vector2,
	readableScale: number,
}

local function point(input: InputObject): Vector2
	return Vector2.new(input.Position.X, input.Position.Y)
end

function Camera.mount(field: Frame, canvas: Frame, bounds: Vector2, options: Options?): Controls
	field.Active = true
	field.ClipsDescendants = true
	local scope = Scope.new(canvas)
	local scale = Gui.scale(canvas)
	local fit, magnification = 1, 1
	local center = bounds / 2
	local hasSize = false
	local motion: Tween? = nil

	local function cancel()
		if motion then
			motion:Cancel()
			motion = nil
			local position = canvas.Position
			center = (field.AbsoluteSize / 2 - Vector2.new(position.X.Offset, position.Y.Offset))
				/ scale.Scale
		end
	end

	local function place(at: Vector2, animated: boolean?)
		center = Vector2.new(math.clamp(at.X, 0, bounds.X), math.clamp(at.Y, 0, bounds.Y))
		local position = field.AbsoluteSize / 2 - center * scale.Scale
		local goal = UDim2.fromOffset(math.round(position.X), math.round(position.Y))
		if animated and not Theme.reduced() then
			motion = Theme.tween(canvas, FOCUS, { Position = goal })
		else
			canvas.Position = goal
		end
	end

	local function resize()
		local size = field.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			if motion then
				motion:Cancel()
				motion = nil
			end
			fit = math.min(size.X / bounds.X, size.Y / bounds.Y) * 0.94
			if not hasSize and options and fit < options.readableScale then
				magnification = options.readableScale / fit
				center = options.initialFocus
			end
			hasSize = true
			scale.Scale = fit * magnification
			place(center)
		end
	end

	local function transform(factor: number, before: Vector2, after: Vector2)
		cancel()
		local middle = field.AbsoluteSize / 2
		local pivot = center + (before - middle) / scale.Scale
		local maxZoom = if options then math.max(2.8, 2 * options.readableScale / fit) else 2.8
		magnification = math.clamp(magnification * factor, 0.72, maxZoom)
		scale.Scale = fit * magnification
		place(pivot - (after - middle) / scale.Scale)
	end

	local consumed = setmetatable({} :: { [InputObject]: boolean? }, { __mode = "k" })
	local mouse: InputObject? = nil
	local mouseOrigin, mouseLast = Vector2.zero, Vector2.zero
	local touches: { InputObject } = {}
	local origins: { [InputObject]: Vector2 } = {}
	local positions: { [InputObject]: Vector2 } = {}
	local function localPoint(input: InputObject): Vector2
		return point(input) - field.AbsolutePosition
	end
	local function inside(at: Vector2): boolean
		local size = field.AbsoluteSize
		return at.X >= 0 and at.X <= size.X and at.Y >= 0 and at.Y <= size.Y
	end
	local function move(
		input: InputObject,
		origin: Vector2,
		previous: Vector2,
		nextPoint: Vector2
	): Vector2
		if consumed[input] or (nextPoint - origin).Magnitude >= DRAG_DISTANCE then
			consumed[input] = true
			transform(1, previous, nextPoint)
			return nextPoint
		end
		return previous
	end

	scope.add(UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		local at = localPoint(input)
		if not inside(at) then
			return
		end
		consumed[input] = nil
		if kind == Enum.UserInputType.MouseButton1 then
			mouse = input
			mouseOrigin, mouseLast = at, at
		else
			table.insert(touches, input)
			origins[input], positions[input] = at, at
			if #touches > 1 then
				for _, touch in touches do
					consumed[touch] = true
				end
			end
		end
	end))

	scope.add(UserInputService.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		local held = mouse
		if kind == Enum.UserInputType.MouseMovement and held then
			mouseLast = move(held, mouseOrigin, mouseLast, localPoint(input))
		elseif kind == Enum.UserInputType.MouseWheel then
			local at = localPoint(input)
			if inside(at) then
				transform(1.16 ^ input.Position.Z, at, at)
			end
		elseif kind == Enum.UserInputType.Touch then
			local previous = positions[input]
			if previous then
				local at = localPoint(input)
				if #touches == 1 then
					positions[input] = move(input, origins[input], previous, at)
				else
					positions[input] = at
					local other = if input == touches[1]
						then touches[2]
						elseif input == touches[2] then touches[1]
						else nil
					if other then
						local partner = positions[other]
						local distance = (partner - previous).Magnitude
						local factor = if distance > 2
							then (partner - at).Magnitude / distance
							else 1
						transform(factor, (partner + previous) / 2, (partner + at) / 2)
					end
				end
			end
		end
	end))

	scope.add(UserInputService.InputEnded:Connect(function(input)
		if input == mouse then
			mouse = nil
		end
		local index = table.find(touches, input)
		if index then
			table.remove(touches, index)
			origins[input], positions[input] = nil, nil
		end
	end))
	scope.add(UserInputService.WindowFocusReleased:Connect(function()
		if mouse then
			consumed[mouse] = true
		end
		mouse = nil
		for _, touch in touches do
			consumed[touch] = true
		end
		table.clear(touches)
		table.clear(origins)
		table.clear(positions)
	end))
	scope.add(field:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	scope.onDestroy(cancel)
	resize()

	return {
		isTap = function(input)
			return not consumed[input]
		end,
		focus = function(at)
			cancel()
			place(at, true)
		end,
		zoom = function(factor)
			local middle = field.AbsoluteSize / 2
			transform(factor, middle, middle)
		end,
		reset = function()
			cancel()
			magnification = 1
			scale.Scale = fit
			place(bounds / 2)
		end,
	}
end

return Camera
