--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local StatNames = require(script.Parent.StatNames)

local function value(effect: Types.UpgradeEffect, level: number): string
	if effect.kind == "mult" then
		return "x" .. BigNum.format(effect.perLevel ^ level)
	elseif effect.kind == "add" then
		return "+" .. BigNum.format(effect.perLevel * level)
	end
	return if level > 0 then "ON" else "OFF"
end

return function(effect: Types.UpgradeEffect, level: number, maximum: number): string
	level = math.clamp(level, 0, maximum)
	local current = value(effect, level)
	local nextValue = if level >= maximum then "MAX" else value(effect, level + 1)
	return StatNames[effect.stat] .. "  " .. current .. " → " .. nextValue
end
