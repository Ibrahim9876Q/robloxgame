--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)
local Types = require(ReplicatedStorage.Shared.Types)
local Theme = require(script.Parent.Parent.Theme)
local Scope = require(script.Parent.Parent.Scope)

local Counter = {}

function Counter.bind(label: TextLabel, initial: Types.BigNum): (Types.BigNum, boolean?) -> ()
	local clock = Instance.new("NumberValue")
	clock.Name = "CounterTween"
	clock.Value = 1
	clock.Parent = label
	local target = initial
	local displayed = initial
	local origin = initial
	local motion: Tween? = nil
	local scope = Scope.new(label)

	local function draw(value: Types.BigNum)
		displayed = value
		local formatted = BigNum.format(value)
		if label.Text ~= formatted then
			label.Text = formatted
		end
	end

	scope.add(clock.Changed:Connect(function(alpha)
		if alpha == 1 then
			draw(target)
		else
			draw(BigNum.add(BigNum.mulNum(origin, 1 - alpha), BigNum.mulNum(target, alpha)))
		end
	end))
	scope.onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)
	draw(initial)

	return function(value: Types.BigNum, instant: boolean?)
		if BigNum.eq(value, target) then
			if instant and motion then
				motion:Cancel()
				draw(target)
			end
			return
		end
		if motion then
			motion:Cancel()
		end
		origin = displayed
		target = value
		if instant then
			clock.Value = 1
			draw(target)
		else
			clock.Value = 0
			motion = Theme.tween(clock, Theme.soft, { Value = 1 })
		end
	end
end

return Counter
