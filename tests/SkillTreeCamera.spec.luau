--!strict
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

type Listeners<T> = { (T) -> () }
local function signal<T>()
	local listeners: Listeners<T> = {}
	return {
		Connect = function(_, listener: (T) -> ())
			table.insert(listeners, listener)
			return {
				Disconnect = function()
					local index = table.find(listeners, listener)
					if index then
						table.remove(listeners, index)
					end
				end,
			}
		end,
		fire = function(value: T)
			for _, listener in listeners do
				listener(value)
			end
		end,
	}
end

local began = signal()
local changed = signal()
local ended = signal()
local released = signal()
local resized = signal()
local scale = { Scale = 1 }
local input = {
	InputBegan = began,
	InputChanged = changed,
	InputEnded = ended,
	WindowFocusReleased = released,
}
local Connections: { { Disconnect: () -> () } } = {}
local cleanups: { () -> () } = {}
local scope = {
	add = function(connection)
		table.insert(Connections, connection)
	end,
	onDestroy = function(callback)
		table.insert(cleanups, callback)
	end,
}
local vec = roblox.Vector2.new
local scaleProps = roblox.UDim2.fromOffset
local field = {
	AbsoluteSize = vec(400, 300),
	AbsolutePosition = vec(20, 35),
	GetPropertyChangedSignal = function()
		return resized
	end,
}
local canvas = { Position = scaleProps(0, 0) }
local cameraModule = luau.load(fs.readFile("src/client/UI/SkillTreeCamera.luau"), {
	environment = {
		Enum = roblox.Enum,
		TweenInfo = { new = function() end },
		Vector2 = roblox.Vector2,
		UDim2 = roblox.UDim2,
		game = {
			GetService = function()
				return input
			end,
		},
		script = {
			Parent = {
				Components = {
					Gui = {
						scale = function()
							return scale
						end,
					},
				},
				Scope = {
					new = function()
						return scope
					end,
				},
				Theme = {
					reduced = function()
						return true
					end,
				},
			},
		},
		require = function(value)
			return value
		end,
	},
})()
local camera = cameraModule.mount(field, canvas, vec(400, 300))
local InputType = roblox.Enum.UserInputType
local function pointer(kind, x: number, y: number, z: number?)
	return { UserInputType = kind, Position = roblox.Vector3.new(x, y, z or 0) }
end
local function offset(): Vector2
	local p = canvas.Position
	return vec(p.X.Offset, p.Y.Offset)
end
local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local start = offset()
assert(near(scale.Scale, 0.94))
local click = pointer(InputType.MouseButton1, 200, 150)
began.fire(click)
changed.fire(pointer(InputType.MouseMovement, 203, 152))
ended.fire(click)
assert(camera.isTap(click) and offset() == start)

local drag = pointer(InputType.MouseButton1, 200, 150)
began.fire(drag)
changed.fire(pointer(InputType.MouseMovement, 250, 170))
ended.fire(drag)
assert(not camera.isTap(drag))
assert(offset() == start + vec(50, 20))

camera.reset()
changed.fire(pointer(InputType.MouseWheel, 0, 0, 1))
assert(offset() == start and near(scale.Scale, 0.94))
local cursor = vec(110, 95)
local beforeZoom = (cursor - start) / scale.Scale
changed.fire(pointer(InputType.MouseWheel, 130, 130, 1))
local afterZoom = (cursor - offset()) / scale.Scale
assert((beforeZoom - afterZoom).Magnitude < 1)
assert(near(scale.Scale, 0.94 * 1.16))

camera.reset()
local finger1 = pointer(InputType.Touch, 180, 140)
local finger2 = pointer(InputType.Touch, 260, 140)
began.fire(finger1)
began.fire(finger2)
finger1.Position = roblox.Vector3.new(160, 140, 0)
changed.fire(finger1)
assert(near(scale.Scale, 0.94 * 1.25))
ended.fire(finger1)
ended.fire(finger2)
assert(not camera.isTap(finger1) and not camera.isTap(finger2))

camera.focus(vec(320, 60))
assert((offset() + vec(320, 60) * scale.Scale - field.AbsoluteSize / 2).Magnitude < 1)
field.AbsoluteSize = vec(300, 300)
resized.fire(nil)
assert((offset() + vec(320, 60) * scale.Scale - field.AbsoluteSize / 2).Magnitude < 1)

local interrupted = pointer(InputType.Touch, 100, 100)
began.fire(interrupted)
released.fire(nil)
assert(not camera.isTap(interrupted))
for _, connection in Connections do
	connection.Disconnect()
end
for _, cleanup in cleanups do
	cleanup()
end
local stopped = offset()
changed.fire(pointer(InputType.MouseWheel, 130, 130, 1))
assert(offset() == stopped)

print("Skill tree camera: click, drag, cursor zoom, pinch, focus, resize, and teardown passed")
