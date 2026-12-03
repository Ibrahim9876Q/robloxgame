--!strict
local RunService = game:GetService("RunService")
local BigNum = require(game:GetService("ReplicatedStorage").Shared.Util.BigNum)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Catalog = require(script.Parent.RuneCatalog)
local Theme = require(script.Parent.Theme)
local RuneGainFeed = {}

local MAX_LINES = 8
local FADE = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 3.6)

function RuneGainFeed.mount(
	root: Frame,
	feed: typeof(require(script.Parent.Parent.Controllers.RuneController).feed)
)
	local stack =
		Gui.frame(root, "RuneGains", UDim2.fromScale(0.255, 0.29), UDim2.fromScale(0.985, 0.867))
	stack.AnchorPoint = Vector2.new(1, 1)
	local layout = Gui.list(stack, 0)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(270, 198)
	cap.Parent = stack
	local scope = Scope.new(stack)
	local labels: { TextLabel } = {}
	local fades: { [number]: Tween? } = {}
	local pending: { [number]: number } = {}
	local nextRow, order = 1, 0
	for index = 1, MAX_LINES do
		local label =
			Gui.text(stack, "", UDim2.fromScale(1, 1 / MAX_LINES), UDim2.fromScale(0, 0), 19, true)
		label.TextXAlignment = Enum.TextXAlignment.Right
		label.Visible = false
		labels[index] = label
	end
	local function resize()
		local view = root.AbsoluteSize
		stack.Position = UDim2.fromScale(0.985, if view.X < view.Y then 0.78 else 0.867)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	scope.add(feed:Connect(function(gain)
		local def = Catalog.byId[gain.runeId]
		if def and gain.amount > 0 then
			local tier = Catalog.tier(def)
			pending[tier] = (pending[tier] or 0) + gain.amount
		end
	end))
	local elapsed = 0
	scope.add(RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 1 then
			return
		end
		elapsed = 0
		for tier, rarity in Catalog.tiers do
			local amount = pending[tier]
			if amount then
				order -= 1
				local index = nextRow
				local label = labels[index]
				local old = fades[index]
				if old then
					old:Cancel()
				end
				label.Text = "+" .. BigNum.format(amount) .. " " .. rarity.name
				label.TextColor3 = rarity.color
				label.TextTransparency = 0
				label.TextStrokeTransparency = 0.25
				label.LayoutOrder = order
				label.Visible = true
				local fade =
					Theme.tween(label, FADE, { TextTransparency = 1, TextStrokeTransparency = 1 })
				fades[index] = fade
				fade.Completed:Once(function(playback)
					if playback == Enum.PlaybackState.Completed and fades[index] == fade then
						fades[index] = nil
						label.Visible = false
					end
				end)
				nextRow = index % MAX_LINES + 1
			end
		end
		table.clear(pending)
	end))
	scope.onDestroy(function()
		for _, tween in fades do
			if tween then
				tween:Cancel()
			end
		end
	end)
end

return RuneGainFeed
