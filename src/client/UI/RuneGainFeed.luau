--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)
local Gui = require(script.Parent.Components.Gui)
local Counter = require(script.Parent.Components.Counter)
local Scope = require(script.Parent.Scope)
local Catalog = require(script.Parent.RuneCatalog)
local Batch = require(script.Parent.RuneGainBatch)
local Motion = require(script.Parent.RuneGainMotion)
local Theme = require(script.Parent.Theme)
local Style = require(script.Parent.Kit.Style)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Palette = require(script.Parent.Kit.Palette)
local Navigation = require(script.Parent.Navigation)
local ScreenShake = require(script.Parent.ScreenShake)

local RuneGainFeed = {}
local MAX_ROWS = 7
local BATCH_INTERVAL = 0.20
local LIFETIME = 3.3
local CENTER = UDim2.fromScale(0.5, 0.5)
local ZERO = BigNum.zero()

type Row = {
	root: Frame,
	amountLabel: TextLabel,
	nameLabel: TextLabel,
	fill: UIGradient,
	border: UIStroke,
	tile: Frame,
	tileFill: UIGradient,
	tileBorder: UIStroke,
	icon: Frame,
	pulse: (Color3, number, boolean, boolean) -> (),
	reset: () -> (),
	key: string,
	timer: thread?,
	target: Types.BigNum,
	setCount: (Types.BigNum, boolean?) -> (),
}

local function formatGain(value: Types.BigNum): string
	return "+" .. BigNum.format(if value.e < 3 then math.round(BigNum.toNumber(value)) else value)
end

local function makeRow(parent: Frame): Row
	local root = Gui.frame(parent, "RuneGain", UDim2.fromScale(1, 1))
	root.Visible = false
	local card = Gui.frame(root, "Card", UDim2.fromScale(1, 1))
	card.AnchorPoint = Vector2.new(1, 0.5)
	card.Position = UDim2.fromScale(1, 0.5)
	local fill, border = Gui.panelFace(card, Theme.rare)
	local icon =
		Gui.frame(card, "SpinningRune", UDim2.fromScale(0.19, 0.84), UDim2.fromScale(0.105, 0.5))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 3
	local tileFill, tileBorder = Gui.panelFace(icon, Theme.rare)
	local glyph = Glyphs.draw(icon, "runes", UDim2.fromScale(0.72, 0.72), CENTER)
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	local name = Style.text(card, "", {
		size = UDim2.fromScale(0.76, 0.35),
		position = UDim2.fromScale(0.22, 0.095),
		textSize = 23,
		align = Enum.TextXAlignment.Left,
	})
	local amount = Style.text(card, "", {
		size = UDim2.fromScale(0.76, 0.5),
		position = UDim2.fromScale(0.22, 0.43),
		textSize = 32,
		align = Enum.TextXAlignment.Left,
	})
	name.ZIndex, amount.ZIndex = 3, 3
	local pulse, reset = Motion.new(card, icon, amount)
	return {
		root = root,
		amountLabel = amount,
		nameLabel = name,
		fill = fill,
		border = border,
		tile = icon,
		tileFill = tileFill,
		tileBorder = tileBorder,
		icon = glyph,
		pulse = pulse,
		reset = reset,
		key = "",
		target = ZERO,
		setCount = Counter.bind(amount, ZERO, formatGain),
	}
end

local function stopTimer(row: Row)
	if row.timer then
		task.cancel(row.timer)
		row.timer = nil
	end
end

function RuneGainFeed.mount(
	root: Frame,
	feed: typeof(require(script.Parent.Parent.Controllers.RuneController).feed)
)
	local stack = Gui.frame(root, "RuneGains", UDim2.fromOffset(0, 0))
	stack.AnchorPoint = Vector2.new(1, 1)
	local layout = Gui.list(stack, 4)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	local scope = Scope.new(stack)
	local playerGui = root:FindFirstAncestorWhichIsA("PlayerGui")
	local rows: { Row } = {}
	local active: { Row } = {}
	local pending: { [string]: Batch.Gain } = {}
	local batchKeys: { [string]: boolean } = {}
	local maxRows = MAX_ROWS
	local menuOpen = false
	local reduced = Theme.reduced()
	local order = 0
	local flushTimer: thread? = nil
	local lastSound = -math.huge
	local lastBurst = -math.huge
	local sound = Instance.new("Sound")
	sound.Name = "RuneGainChime"
	sound.SoundId = "rbxasset://sounds/volume_slider.ogg"
	sound.Volume = 0.12
	sound.Parent = stack

	local function hide(row: Row)
		stopTimer(row)
		row.reset()
		row.root.Visible = false
		row.key = ""
		row.target = ZERO
		row.setCount(ZERO, true)
		row.root.Parent = nil
	end

	local function fit()
		local view = root.AbsoluteSize
		if view.X <= 0 or view.Y <= 0 then
			return
		end
		local portrait = view.X < view.Y
		local compact = view.Y < 600 or portrait
		local inset = if playerGui then playerGui:GetAttribute("LeaderboardInset") else nil
		local edge = if compact then 8 else 10
		local listOpen = typeof(inset) == "number" and inset > 0
		maxRows = if portrait
			then (if menuOpen then 1 else 3)
			elseif compact then (if listOpen or menuOpen then 1 else 2)
			else MAX_ROWS
		local width = math.floor(
			math.min(
				if compact then 224 else 324,
				if portrait
					then view.X * 0.57
					elseif compact and menuOpen then view.X * 0.14 - edge
					else view.X * 0.23
			)
		)
		local rowHeight = if compact
			then 48
			else math.round(64 * math.clamp(view.Y / 1080, 0.75, 1.1))
		local gap = if compact then 5 else 6
		local bottom = if portrait and menuOpen
			then math.round(view.Y * 0.18) + 7
			elseif portrait then 205
			elseif compact then 98
			else 16
		stack.Position = UDim2.new(1, -edge, 1, -bottom)
		stack.Size = UDim2.fromOffset(math.max(1, width), (rowHeight + gap) * maxRows - gap)
		layout.Padding = UDim.new(0, gap)
		local tileSize = math.round(math.min(rowHeight * 0.76, width * 0.255))
		local textX = tileSize + (if compact then 11 else 18)
		for _, row in rows do
			row.root.Size = UDim2.new(1, 0, 0, rowHeight)
			row.tile.Size = UDim2.fromOffset(tileSize, tileSize)
			row.tile.Position =
				UDim2.new(0, math.round((textX + (if compact then 0 else 2)) / 2), 0.5, 0)
			row.nameLabel.Position = UDim2.new(0, textX, 0.095, 0)
			row.nameLabel.Size = UDim2.new(1, -textX - 6, 0.35, 0)
			row.amountLabel.Position = UDim2.new(0, textX, 0.43, 0)
			row.amountLabel.Size = UDim2.new(1, -textX - 6, 0.5, 0)
		end
		while #active > maxRows do
			hide(table.remove(active, 1) :: Row)
		end
	end

	local function takeRow(key: string): (Row, boolean)
		for index, row in active do
			if row.key == key then
				table.remove(active, index)
				return row, false
			end
		end
		if #active >= maxRows then
			for index, row in active do
				if not batchKeys[row.key] then
					table.remove(active, index)
					hide(row)
					break
				end
			end
		end
		for _, row in rows do
			if not row.root.Visible then
				row.root.Parent = stack
				return row, true
			end
		end
		local row = makeRow(stack)
		table.insert(rows, row)
		fit()
		return row, true
	end

	local function drawGain(gain: Batch.Gain, featured: boolean)
		local id = gain.id
		local def = if id then Catalog.byId[id] else nil
		local tier = if def then Catalog.tier(def) else 1
		local rarity = Catalog.tiers[tier]
		local color = if def
			then Palette[string.lower(rarity.name)] or rarity.color
			else Theme.muted
		local row, fresh = takeRow(id or "@other")
		row.key = id or "@other"
		row.target = BigNum.add(row.target, BigNum.new(gain.amount))
		order += 1
		row.root.LayoutOrder = -order
		row.root.Visible = true
		row.nameLabel.Text = if def then string.upper(def.name) else "OTHER RUNES"
		row.nameLabel.TextColor3 = Theme.readable(color)
		row.amountLabel.TextColor3 = color:Lerp(Theme.text, 0.25)
		row.fill.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.raised:Lerp(color, if featured then 0.69 else 0.48)),
			ColorSequenceKeypoint.new(0.52, Theme.surface:Lerp(color, 0.36)),
			ColorSequenceKeypoint.new(1, Theme.ink:Lerp(color, 0.18)),
		})
		row.border.Color = Theme.ink:Lerp(color, if featured then 0.62 else 0.36)
		if fresh then
			row.tileFill.Color =
				ColorSequence.new(color:Lerp(Theme.text, 0.27), Theme.ink:Lerp(color, 0.56))
			row.tileBorder.Color = Theme.ink:Lerp(color, 0.19)
			for _, part in row.icon:GetChildren() do
				if part:IsA("Frame") and part.BackgroundColor3 ~= Style.black then
					part.BackgroundColor3 = Theme.readable(color)
				end
			end
		end
		row.setCount(row.target, reduced)
		if tier >= 3 then
			ScreenShake.runeCard()
		end
		if not reduced then
			local now = os.clock()
			local burst = featured and (fresh or now - lastBurst >= 0.85)
			if burst then
				lastBurst = now
			end
			row.pulse(color, tier, burst, fresh)
		end

		stopTimer(row)
		row.timer = task.delay(LIFETIME, function()
			row.timer = nil
			local index = table.find(active, row)
			if index then
				table.remove(active, index)
			end
			hide(row)
		end)
		table.insert(active, row)
	end

	local function flush()
		flushTimer = nil
		local gains = Batch.take(pending, maxRows)
		if #gains == 0 then
			return
		end
		table.clear(batchKeys)
		for _, gain in gains do
			batchKeys[gain.id or "@other"] = true
		end
		-- The featured rarest result from each batch has the top slot.
		for index = #gains, 1, -1 do
			drawGain(gains[index], index == 1)
		end
		if reduced then
			return
		end
		local now = os.clock()
		if now - lastSound >= 0.85 then
			lastSound = now
			sound.PlaybackSpeed = if gains[1].rarity >= 1000 then 1.4 else 1.13
			sound:Play()
		end
	end

	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	if playerGui then
		scope.add(playerGui:GetAttributeChangedSignal("LeaderboardInset"):Connect(fit))
	end
	scope.add(Navigation.changed:Connect(function(page)
		menuOpen = page ~= nil
		fit()
	end))
	fit()
	scope.add(feed:Connect(function(gain)
		local def = Catalog.byId[gain.runeId]
		if def then
			Batch.add(pending, gain.runeId, gain.amount, def.chance)
			if not flushTimer and next(pending) then
				flushTimer = task.delay(BATCH_INTERVAL, flush)
			end
		end
	end))
	scope.state(function(state)
		local nextReduced = state.data.settings.reducedEffects
		if nextReduced and not reduced then
			sound:Stop()
			for _, row in active do
				row.reset()
				row.setCount(row.target, true)
			end
		end
		reduced = nextReduced
	end)
	scope.onDestroy(function()
		if flushTimer then
			task.cancel(flushTimer)
		end
		for _, row in rows do
			stopTimer(row)
			if row.root.Parent == nil then
				row.root:Destroy()
			end
		end
	end)
end

return RuneGainFeed
