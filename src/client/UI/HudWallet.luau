--!strict
-- Ref 01 and phase 9 HUD, at 1920×1080: ~198×42 px, ~7 px from the
-- left, 6–7 px gaps, center stack near y=550. Near-black RGB (12,10,14)
-- 30% transparent, 1–2 px tinted rim, ~2 px corners. Text 18–21 px
-- (long names 12–15 px), 2 px outline, 10 px left inset, two-stop tint
-- gradient. Watermark ~30×30 px, 50% opacity. Essence plus ~28 px square;
-- 12 px white gain caption over the gap below it.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local BigNum = require(Shared.Util.BigNum)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Style = require(script.Parent.Kit.Style)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Navigation = require(script.Parent.Navigation)

local HudWallet = {}
local zero = BigNum.zero()
local incomeWindow = 60
local currencyZones: { [Types.CurrencyId]: Types.ZoneId } = {
	runeDust = "rune_sanctum",
	energy = "storm_spire",
	stardust = "starfall_isle",
	moonstone = "lunar_crater",
	nebulaGas = "nebula_drift",
	cometShards = "comet_reach",
	solarFlux = "solar_array",
	voidMatter = "void_singularity",
	starlight = "constellation_peak",
	quasarCores = "starfall_isle",
}
type Render = (Types.ClientState) -> boolean
type Row = { panel: Frame, set: (Types.BigNum, boolean) -> () }
type Sample = { second: number, amount: Types.BigNum }

local function makeRow(parent: Frame, def: Types.CurrencyDef): Row
	local essence = def.id == "essence"
	local color = Kit.colors[def.id]
	local panel = Kit.panel(parent, {
		size = UDim2.fromScale(1, 42 / 636),
		position = UDim2.fromScale(0, 0),
		border = color,
	})
	panel.Name = def.id
	panel.LayoutOrder = def.order
	panel.Visible = false
	local text = Kit.text(panel, "", {
		size = UDim2.fromScale(0.76, 0.84),
		position = UDim2.fromScale(0.055, 0.08),
		colors = { color:Lerp(Style.white, 0.47), color },
		stroke = 1.8,
		textSize = if #def.name >= 13 then 15 else 21,
		align = Enum.TextXAlignment.Left,
	})
	if essence then
		local plus = Style.button(panel, UDim2.fromScale(0.16, 0.73), UDim2.fromScale(0.79, 0.135))
		plus.Name = "OpenShop"
		Style.ribbon(plus, Color3.fromRGB(68, 70, 77))
		Gui.square(plus)
		Gui.stroke(plus, Color3.fromRGB(175, 174, 166), 1, 0.35)
		Kit.text(plus, "+", {
			size = UDim2.fromScale(0.91, 0.93),
			position = UDim2.fromScale(0.045, 0.015),
			textSize = 30,
			stroke = 1.4,
		})
		Style.press(plus, function()
			Navigation.open:Fire("shop")
		end)
	else
		local mark = Instance.new("CanvasGroup")
		mark.Name = "Watermark"
		mark.Size = UDim2.fromScale(0.172, 0.92)
		mark.Position = UDim2.fromScale(0.815, 0.04)
		mark.BackgroundTransparency = 1
		mark.GroupTransparency = 0.53
		mark.Parent = panel
		Glyphs.draw(mark, def.id, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), color)
	end

	local blend = Instance.new("NumberValue")
	blend.Parent = panel
	local scope = Scope.new(panel)
	local target, origin, displayed = zero, zero, zero
	local tween: Tween? = nil
	local prefix = def.name .. ": "
	local function paint(value: Types.BigNum)
		displayed = value
		text.Text = prefix .. BigNum.format(value)
	end
	paint(zero)
	scope.add(blend.Changed:Connect(function(alpha)
		paint(
			if alpha >= 1
				then target
				else BigNum.add(BigNum.mulNum(origin, 1 - alpha), BigNum.mulNum(target, alpha))
		)
	end))
	scope.onDestroy(function()
		if tween then
			tween:Cancel()
		end
	end)

	return {
		panel = panel,
		set = function(value, instant)
			if tween and (instant or not BigNum.eq(value, target)) then
				tween:Cancel()
				tween = nil
			end
			if instant then
				if not BigNum.eq(displayed, value) then
					paint(value)
				end
				target = value
			elseif not BigNum.eq(value, target) then
				origin, target = displayed, value
				blend.Value = 0
				tween = Theme.tween(blend, Theme.soft, { Value = 1 })
			end
		end,
	}
end

function HudWallet.mount(root: Frame, scope: Scope.Scope): Render
	local wallet = Gui.frame(
		root,
		"CurrencyStack",
		UDim2.fromScale(198 / 1920, 636 / 1080),
		UDim2.fromScale(7 / 1920, 0.5)
	)
	wallet.AnchorPoint = Vector2.new(0, 0.5)
	Gui.aspect(wallet, 198 / 636)
	local function fit()
		local view = root.AbsoluteSize
		local compact = view.Y > 0 and view.Y < 600 and view.X > view.Y
		wallet.Size = if compact
			then UDim2.fromScale(0.145, 0.73)
			else UDim2.fromScale(198 / 1920, 636 / 1080)
	end
	scope.add(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()
	local layout = Gui.list(wallet, 0)
	layout.Padding = UDim.new(6.5 / 636, 0)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center

	local rows: { [string]: Row } = {}
	for _, def in Config.Currencies do
		rows[def.id] = makeRow(wallet, def)
	end
	local first = rows.essence.panel
	first.ZIndex = 2
	local gainLabel = Kit.text(first, "", {
		size = UDim2.fromScale(0.65, 0.32),
		position = UDim2.fromScale(0.385, 0.895),
		align = Enum.TextXAlignment.Right,
		stroke = 1.5,
		textSize = 13,
	})
	gainLabel.FontFace = Kit.font("Bold")
	gainLabel.Visible = false
	local samples: { [number]: Sample } = {}
	local since = math.floor(os.clock())
	local function drawGain()
		local now = math.floor(os.clock())
		local total = zero
		for index, sample in samples do
			if now - sample.second < incomeWindow then
				total = BigNum.add(total, sample.amount)
			else
				samples[index] = nil
			end
		end
		gainLabel.Visible = BigNum.gt(total, zero)
		if gainLabel.Visible then
			local seconds = math.clamp(now - since, 1, incomeWindow)
			local caption = "+" .. BigNum.format(total) .. " in " .. tostring(seconds) .. "s"
			if caption ~= gainLabel.Text then
				gainLabel.Text = caption
			end
		end
	end
	scope.add(
		Net.event("EssenceCollected").OnClientEvent
			:Connect(function(_ids: { number }, amount: Types.BigNum)
				local second = math.floor(os.clock())
				local index = second % incomeWindow
				local sample = samples[index]
				if sample and sample.second == second then
					sample.amount = BigNum.add(sample.amount, amount)
				else
					samples[index] = { second = second, amount = amount }
				end
			end)
	)
	local timer = task.spawn(function()
		while true do
			task.wait(1)
			drawGain()
		end
	end)
	scope.onDestroy(function()
		task.cancel(timer)
	end)

	return function(state)
		local data = state.data
		local changed = false
		for _, def in Config.Currencies do
			local id: Types.CurrencyId = def.id
			local row = rows[id]
			local amount = data.currencies[id]
			local zone = currencyZones[id]
			local pinned = data.pinnedCurrencies[id]
			local show = if id == "essence"
				then true
				elseif pinned ~= nil then pinned
				else BigNum.gt(amount, zero)
					or (zone ~= nil and data.zones[zone] == true)
					or (id == "shards" and data.ascensions > 0)
					or (id == "aether" and data.transcendences > 0)
			if show then
				row.set(amount, not row.panel.Visible or data.settings.reducedEffects)
			end
			changed = changed or row.panel.Visible ~= show
			row.panel.Visible = show
		end
		return changed
	end
end

return HudWallet
