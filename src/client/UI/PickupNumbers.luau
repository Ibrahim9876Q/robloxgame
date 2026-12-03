--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Gui = require(script.Parent.Components.Gui)

local PickupNumbers = {}
local MAX_ACTIVE = 7
local MERGE_WINDOW = 0.035
local RISE = TweenInfo.new(0.72, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.28)

function PickupNumbers.new(
	parent: PlayerGui,
	player: Player,
	scope: Scope.Scope
): (Types.BigNum) -> ()
	local random = Random.new()
	local active: { BillboardGui } = {}
	local pending = BigNum.zero()
	local timer: thread? = nil

	local function clear()
		if timer then
			task.cancel(timer)
		end
		timer = nil
		pending = BigNum.zero()
		local snapshot = table.clone(active)
		table.clear(active)
		for _, gui in snapshot do
			gui:Destroy()
		end
	end

	local function flush()
		timer = nil
		local gain = pending
		pending = BigNum.zero()
		local character = player.Character
		local target = character and character:FindFirstChild("HumanoidRootPart")
		local state = StateController.get()
		if not target or not target:IsA("BasePart") or BigNum.isZero(gain) then
			return
		end
		local reduced = state and state.data.settings.reducedEffects
		local max = if reduced then 3 else MAX_ACTIVE
		while #active >= max do
			local oldest = table.remove(active, 1)
			if oldest then
				oldest:Destroy()
			end
		end

		local gui = Instance.new("BillboardGui")
		gui.Name = "EssencePickup"
		gui.Adornee = target
		gui.ResetOnSpawn = false
		gui.Size = UDim2.fromOffset(160, 46)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = 100
		local offset = Vector3.new(
			if reduced then 0 else random:NextNumber(-1.15, 1.15),
			if reduced then 3 else random:NextNumber(2.65, 3.35),
			if reduced then 0 else random:NextNumber(-0.7, 0.7)
		)
		gui.StudsOffsetWorldSpace = offset
		local text = Gui.text(
			gui,
			"+" .. BigNum.format(gain),
			UDim2.fromScale(1, 1),
			UDim2.fromScale(0, 0),
			35,
			true
		)
		text.TextStrokeTransparency = 0.16
		text.TextStrokeColor3 = Theme.ink
		text.TextColor3 =
			Theme.readable(Theme.tier(if state then state.stats.essenceTier else 1).color)
		gui.Parent = parent
		table.insert(active, gui)

		local lifetime = Scope.new(gui)
		local fade = Theme.tween(text, FADE, { TextTransparency = 1, TextStrokeTransparency = 1 })
		local rise = if reduced
			then nil
			else Theme.tween(
				gui,
				RISE,
				{ StudsOffsetWorldSpace = offset + Vector3.new(0, 2.6, 0) }
			)
		lifetime.add(fade.Completed:Once(function()
			gui:Destroy()
		end))
		lifetime.onDestroy(function()
			fade:Cancel()
			if rise then
				rise:Cancel()
			end
			local index = table.find(active, gui)
			if index then
				table.remove(active, index)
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
