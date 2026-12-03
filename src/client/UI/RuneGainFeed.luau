--!strict
-- Ref 16 and capture-09 at 1080p: seven right-aligned lines, ~19 px
-- text with ~2.25 px black outline at 22 px intervals. Last baseline
-- ~28 px off the bottom and 6 px from right. Colors follow rune rarity.
local BigNum = require(game:GetService("ReplicatedStorage").Shared.Util.BigNum)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Catalog = require(script.Parent.RuneCatalog)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)

local RuneGainFeed = {}
local MAX_LINES = 7
local FADE = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 3.6)
type Row = { label: TextLabel, stroke: UIStroke?, fade: Tween?, edgeFade: Tween? }

function RuneGainFeed.mount(
	root: Frame,
	feed: typeof(require(script.Parent.Parent.Controllers.RuneController).feed)
)
	local stack = Gui.frame(
		root,
		"RuneGains",
		UDim2.fromScale(260 / 1920, 154 / 1080),
		UDim2.fromScale(0.996, 0.975)
	)
	stack.AnchorPoint = Vector2.new(1, 1)
	Gui.aspect(stack, 260 / 154)
	local layout = Gui.list(stack, 0)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	local scope = Scope.new(stack)
	local function fit()
		local view = root.AbsoluteSize
		local compact = view.Y > 0 and view.Y < 600 and view.X > view.Y
		stack.Size = if compact
			then UDim2.fromScale(0.235, 0.205)
			else UDim2.fromScale(260 / 1920, 154 / 1080)
		stack.Position = UDim2.fromScale(0.996, if view.X < view.Y then 0.79 else 0.975)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()
	local rows: { Row } = {}
	local pending: { [string]: number } = {}
	local nextRow, order = 1, 0
	for index = 1, MAX_LINES do
		local label = Kit.text(stack, "", {
			size = UDim2.fromScale(1, 1 / MAX_LINES),
			position = UDim2.fromScale(0, 0),
			textSize = 20,
			align = Enum.TextXAlignment.Right,
			stroke = 2.25,
		})
		label.Visible = false
		rows[index] = { label = label, stroke = label:FindFirstChildOfClass("UIStroke") }
	end
	scope.add(feed:Connect(function(gain)
		if Catalog.byId[gain.runeId] and gain.amount > 0 then
			pending[gain.runeId] = (pending[gain.runeId] or 0) + gain.amount
		end
	end))

	local function flush()
		local gained: { string } = {}
		for id in pending do
			table.insert(gained, id)
		end
		-- Keep the rarest drops when a batch contains more than the visible seven rows.
		table.sort(gained, function(a, b)
			local aDef, bDef = Catalog.byId[a], Catalog.byId[b]
			return if aDef.chance == bDef.chance then a < b else aDef.chance < bDef.chance
		end)
		for index = 1, math.min(MAX_LINES, #gained) do
			local id = gained[index]
			local def = Catalog.byId[id]
			local rarity = Catalog.tiers[Catalog.tier(def)]
			local row = rows[nextRow]
			local label = row.label
			if row.fade then
				row.fade:Cancel()
			end
			if row.edgeFade then
				row.edgeFade:Cancel()
			end
			order += 1
			label.Text = "+" .. BigNum.format(pending[id]) .. " " .. string.upper(def.name)
			label.TextColor3 = rarity.color
			label.TextTransparency = 0
			label.LayoutOrder = order
			label.Visible = true
			if row.stroke then
				row.stroke.Transparency = 0.12
				row.edgeFade = Theme.tween(row.stroke, FADE, { Transparency = 1 })
			end
			local fade = Theme.tween(label, FADE, { TextTransparency = 1 })
			row.fade = fade
			fade.Completed:Once(function(playback)
				if playback == Enum.PlaybackState.Completed and row.fade == fade then
					label.Visible = false
				end
			end)
			nextRow = nextRow % MAX_LINES + 1
		end
		table.clear(pending)
	end
	local timer = task.spawn(function()
		while true do
			task.wait(1)
			if next(pending) then
				flush()
			end
		end
	end)
	scope.onDestroy(function()
		task.cancel(timer)
		for _, row in rows do
			if row.fade then
				row.fade:Cancel()
			end
			if row.edgeFade then
				row.edgeFade:Cancel()
			end
		end
	end)
end

return RuneGainFeed
