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
local UpgradeBoards = require(script.Parent.UpgradeBoards)
local Gui = require(script.Parent.Components.Gui)
local Counter = require(script.Parent.Components.Counter)
local Scope = require(script.Parent.Scope)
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
		size = UDim2.fromScale(0.75, 0.89),
		position = UDim2.fromScale(0.047, 0.055),
		colors = { color:Lerp(Style.white, 0.47), color },
		stroke = 1.8,
		textSize = if #def.name >= 13 then 17 else 23,
		align = Enum.TextXAlignment.Left,
	})
	if essence then
		local plus = Style.button(panel, UDim2.fromScale(0.16, 0.73), UDim2.fromScale(0.79, 0.135))
		plus.Name = "OpenShop"
		Style.ribbon(plus, Color3.fromRGB(68, 70, 77))
		Gui.square(plus)
		Gui.stroke(plus, Style.black, 3).BorderStrokePosition = Enum.BorderStrokePosition.Inner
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
		Glyphs.draw(
			panel,
			def.id,
			UDim2.fromScale(0.17, 0.74),
			UDim2.fromScale(0.815, 0.13),
			color:Lerp(Style.black, 0.27)
		)
	end

	local prefix = def.name .. ": "
	local set = Counter.bind(text, zero, function(value)
		return prefix .. BigNum.format(value)
	end)
	return { panel = panel, set = set }
end

function HudWallet.mount(root: Frame, scope: Scope.Scope): Render
	local wallet = Gui.frame(
		root,
		"CurrencyStack",
		UDim2.fromScale(198 / 1920, 636 / 1080),
		UDim2.fromScale(7 / 1920, 0.5)
	)
	wallet.AnchorPoint = Vector2.new(0, 0.5)
	local function fit()
		local view = root.AbsoluteSize
		local portrait = view.X < view.Y
		local compact = view.Y < 600
		local height =
			math.round(view.Y * (if portrait then 0.49 elseif compact then 0.56 else 636 / 1080))
		local width =
			math.round(view.X * (if portrait then 0.36 elseif compact then 0.145 else 215 / 1920))
		wallet.Size = UDim2.fromOffset(width, height)
		wallet.Position = UDim2.new(
			0,
			if compact then 5 else 9,
			if compact and not portrait then 0.395 else 0.48,
			0
		)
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
					or (id == "shards" and UpgradeBoards.rebirthUnlocked(data))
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
