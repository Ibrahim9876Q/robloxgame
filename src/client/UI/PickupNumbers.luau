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
local MERGE_WINDOW = 0.15
local RISE = TweenInfo.new(0.80, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.44)

function PickupNumbers.new(
	parent: PlayerGui,
	player: Player,
	scope: Scope.Scope
): (Types.BigNum) -> ()
	local random = Random.new()
	local active: { BillboardGui } = {}
	local pending = BigNum.zero()
	local pendingTier = 1
	local timer: thread? = nil
	local side = 1
	local alive = true

	local function clear()
		if timer then
			task.cancel(timer)
		end
		timer = nil
		pending = BigNum.zero()
		local snapshot = table.clone(active)
		table.clear(active)
		for _, pickup in snapshot do
			pickup:Destroy()
		end
	end

	local function flush()
		timer = nil
		local gain = pending
		pending = BigNum.zero()
		local character = player.Character
		local target = character and character:FindFirstChild("HumanoidRootPart")
		if not alive or not target or not target:IsA("BasePart") or BigNum.isZero(gain) then
			return
		end

		local state = StateController.get()
		local reduced = state ~= nil and state.data.settings.reducedEffects
		local max = if reduced then 4 else 7
		while #active >= max do
			local oldest = table.remove(active, 1)
			if oldest then
				oldest:Destroy()
			end
		end

		local number = Instance.new("BillboardGui")
		number.Name = "EssencePickup"
		number.Adornee = target
		number.Size = UDim2.fromScale(10, 4)
		number.ResetOnSpawn = false
		number.AlwaysOnTop = true
		number.LightInfluence = 0
		number.MaxDistance = 110
		number.StudsOffset =
			Vector3.new(side * random:NextNumber(1.1, if reduced then 1.65 else 2.65), 0, 0)
		local startHeight = 2.35 + random:NextNumber(-0.24, 0.24)
		number.StudsOffsetWorldSpace = Vector3.new(0, startHeight, 0)
		side = -side

		local text = Gui.text(
			number,
			"+" .. BigNum.format(gain),
			UDim2.fromScale(0.96, 0.92),
			UDim2.fromScale(0.5, 0.5),
			82,
			true
		)
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.TextWrapped = false
		text.TextScaled = true -- setting TextWrapped = false resets TextScaled in current Roblox
		text.TextStrokeTransparency = 1
		text.TextColor3 = Theme.readable(Theme.tier(pendingTier).color)
		local outline = Instance.new("UIStroke")
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		outline.Color = Theme.ink
		outline.Thickness = 3.5
		outline.Parent = text

		number.Parent = parent
		table.insert(active, number)
		local lifetime = Scope.new(number)
		local rise = if reduced then 0.9 else 2.35
		local motion = Theme.tween(
			number,
			RISE,
			{ StudsOffsetWorldSpace = Vector3.new(0, startHeight + rise, 0) }
		)
		local fade = Theme.tween(text, FADE, { TextTransparency = 1 })
		local fadeOutline = Theme.tween(outline, FADE, { Transparency = 1 })
		local pop: Tween? = nil
		if not reduced then
			local zoom = Gui.scale(text)
			zoom.Scale = 0.64
			pop = Theme.tween(zoom, Theme.pop, { Scale = 1 })
		end
		lifetime.add(fade.Completed:Once(function(playback)
			if playback == Enum.PlaybackState.Completed then
				number:Destroy()
			end
		end))
		lifetime.onDestroy(function()
			motion:Cancel()
			fade:Cancel()
			fadeOutline:Cancel()
			if pop then
				pop:Cancel()
			end
			local index = table.find(active, number)
			if index then
				table.remove(active, index)
			end
		end)
	end

	scope.add(player.CharacterRemoving:Connect(clear))
	scope.onDestroy(function()
		alive = false
		clear()
	end)

	return function(value)
		if not alive then
			return
		end
		pending = BigNum.add(pending, value)
		if not timer then
			local tier = player:GetAttribute("EssenceTier")
			local state = StateController.get()
			pendingTier = if typeof(tier) == "number"
				then tier
				elseif state then state.stats.essenceTier
				else 1
			timer = task.delay(MERGE_WINDOW, flush)
		end
	end
end

return PickupNumbers
