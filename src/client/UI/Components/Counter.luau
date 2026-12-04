--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)
local Types = require(ReplicatedStorage.Shared.Types)
local Scope = require(script.Parent.Parent.Scope)

local Counter = {}
local DURATION = 0.28
local REFRESH = 1 / 24

type Update = (number) -> ()
local updates: { [Update]: boolean } = {}
local timer: thread? = nil

local function run()
	while next(updates) do
		task.wait(REFRESH)
		local now = os.clock()
		for update in updates do
			update(now)
		end
	end
	timer = nil
end

function Counter.bind(
	label: TextLabel,
	initial: Types.BigNum,
	format: ((Types.BigNum) -> string)?
): (Types.BigNum, boolean?) -> ()
	local target, displayed, origin = initial, initial, initial
	local startedAt = 0
	local alive = true
	local function draw(value: Types.BigNum)
		displayed = value
		local formatted = if format then format(value) else BigNum.format(value)
		if label.Text ~= formatted then
			label.Text = formatted
		end
	end
	local function update(now: number)
		local alpha = math.clamp((now - startedAt) / DURATION, 0, 1)
		if alpha >= 1 then
			updates[update] = nil
			draw(target)
			return
		end
		local remaining = (1 - alpha) ^ 3
		draw(BigNum.add(BigNum.mulNum(origin, remaining), BigNum.mulNum(target, 1 - remaining)))
	end
	Scope.new(label).onDestroy(function()
		alive = false
		updates[update] = nil
	end)
	draw(initial)

	return function(value: Types.BigNum, instant: boolean?)
		if not alive then
			return
		end
		if instant then
			target = value
			updates[update] = nil
			draw(target)
		elseif not BigNum.eq(value, target) then
			origin, target = displayed, value
			startedAt = os.clock()
			updates[update] = true
			if not timer then
				timer = task.spawn(run)
			end
		end
	end
end

return Counter
