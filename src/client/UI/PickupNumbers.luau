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
local MERGE_WINDOW = 0.15
local RISE = TweenInfo.new(0.80, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.44)

function PickupNumbers.new(
	parent: PlayerGui,
	player: Player,
	scope: Scope.Scope
): (Types.BigNum, Types.CurrencyId?, Vector3?) -> ()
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

	local function show(
		gain: Types.BigNum,
		currency: Types.CurrencyId?,
		position: Vector3?,
		tier: number
	)
		if not alive or gain.m <= 0 then
			return
		end

		local definition = if currency then Theme.currencies[currency] else nil
		local attachment: Attachment? = nil
		local target: Instance
		if position then
			local marker = Instance.new("Attachment")
			marker.Name = "ActivityPickupPosition"
			marker.Parent = Workspace.Terrain
			marker.WorldPosition = position
			attachment = marker
			target = marker
		else
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if not root or not root:IsA("BasePart") then
				return
			end
			target = root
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
		number.Name = if definition then "ActivityPickup" else "EssencePickup"
		number.Adornee = target
		number.Size = if definition then UDim2.fromScale(14, 2.3) else UDim2.fromScale(10, 4)
		number.ResetOnSpawn = false
		number.AlwaysOnTop = true
		number.LightInfluence = 0
		number.MaxDistance = 110
		local startHeight = 2.35 + random:NextNumber(-0.24, 0.24)
		if position then
			startHeight = 0.85
		elseif definition then
			startHeight = 3.7
		else
			number.StudsOffset =
				Vector3.new(side * random:NextNumber(1.1, if reduced then 1.65 else 2.65), 0, 0)
			side = -side
		end
		number.StudsOffsetWorldSpace = Vector3.new(0, startHeight, 0)

		local text = Gui.text(
			number,
			"+" .. BigNum.format(gain) .. (if definition then " " .. definition.name else ""),
			UDim2.fromScale(0.96, 0.92),
			UDim2.fromScale(0.5, 0.5),
			82,
			true
		)
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.TextWrapped = false
		text.TextScaled = true -- setting TextWrapped = false resets TextScaled in current Roblox
		text.TextStrokeTransparency = 1
		text.TextColor3 = if currency
			then Theme.currencyColor(currency, tier)
			else Theme.readable(Theme.tier(tier).color)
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
			if attachment then
				attachment:Destroy()
			end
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

	local function flush()
		timer = nil
		local gain = pending
		pending = BigNum.zero()
		show(gain, nil, nil, pendingTier)
	end

	local function essenceTier(): number
		local tier = player:GetAttribute("EssenceTier")
		local state = StateController.get()
		return if typeof(tier) == "number" then tier elseif state then state.stats.essenceTier else 1
	end

	scope.add(player.CharacterRemoving:Connect(clear))
	scope.onDestroy(function()
		alive = false
		clear()
	end)

	return function(value, currency, position)
		if not alive then
			return
		end
		if currency then
			show(value, currency, position, essenceTier())
			return
		end
		pending = BigNum.add(pending, value)
		if not timer then
			pendingTier = essenceTier()
			timer = task.delay(MERGE_WINDOW, flush)
		end
	end
end

return PickupNumbers
