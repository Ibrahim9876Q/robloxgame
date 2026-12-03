--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Button = require(script.Parent.Components.Button)
local Pill = require(script.Parent.Components.Pill)

local HudWallet = {}
local localCurrencies: { [Types.ZoneId]: { Types.CurrencyId } } = {
	pale_hollow = { "shards" },
	rune_sanctum = { "runeDust" },
	storm_spire = { "energy" },
	rift = { "aether" },
	astral_field = { "aether" },
	starfall_isle = { "stardust", "quasarCores" },
	lunar_crater = { "moonstone" },
	nebula_drift = { "nebulaGas" },
	comet_reach = { "cometShards" },
	solar_array = { "solarFlux" },
	void_singularity = { "voidMatter" },
	constellation_peak = { "starlight" },
}

function HudWallet.mount(root: Frame): (Types.ClientState, Types.ZoneId?) -> ()
	local wallet = Gui.frame(
		root,
		"LocalCurrencies",
		UDim2.fromScale(0.27, 0.46),
		UDim2.fromScale(0.015, 0.029)
	)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(232, 10000)
	limit.Parent = wallet
	local list = Gui.list(wallet, 6)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local pills: { [Types.CurrencyId]: Pill.Pill? } = {}
	local allPills: { [Types.CurrencyId]: Pill.Pill } = {}
	local group = Instance.new("CanvasGroup")
	group.Name = "CurrencyDrawer"
	group.Size = UDim2.fromScale(0.35, 0.59)
	group.BackgroundTransparency = 1
	group.ZIndex = 2
	group.Visible = false
	group.Parent = root
	local max = Instance.new("UISizeConstraint")
	max.MaxSize = Vector2.new(360, 540)
	max.Parent = group
	local drawer = Gui.tintedSlab(
		group,
		"AllCurrencies",
		UDim2.fromScale(0.96, 0.97),
		UDim2.fromScale(0.02, 0.01),
		Theme.rare,
		false
	)
	local title = Gui.left(
		Gui.text(
			drawer,
			"ALL CURRENCIES",
			UDim2.fromScale(0.70, 0.12),
			UDim2.fromScale(0.045, 0.035),
			21,
			true
		)
	)
	title.TextColor3 = Theme.readable(Theme.rare)
	local scroll = Gui.scroll(drawer, UDim2.fromScale(0.94, 0.82), UDim2.fromScale(0.035, 0.15))
	Gui.padding(scroll, 5, 5)
	Gui.list(scroll, 7)

	for _, def in Config.Currencies do
		local fullPill = Pill.new(scroll, def)
		allPills[def.id] = fullPill
	end

	local opened = false
	local state: Types.ClientState? = nil
	local zoneId: Types.ZoneId? = nil
	local motion: Tween? = nil

	local function paint()
		local snapshot = state
		if not snapshot then
			return
		end
		local stats, data = snapshot.stats, snapshot.data
		local visible = if zoneId then localCurrencies[zoneId] else nil
		for _, def in Config.Currencies do
			local id: Types.CurrencyId = def.id
			local pill = pills[id]
			local show = id == "essence" or (visible ~= nil and table.find(visible, id) ~= nil)
			if show and not pill then
				local created = Pill.new(wallet, def)
				created.root.Size = UDim2.fromScale(1, 0.36)
				created.root.LayoutOrder = if id == "essence" then 0 else def.order
				Gui.aspect(created.root, 4.35)
				pills[id] = created
				pill = created
			elseif pill and not show then
				pill.root:Destroy()
				pills[id] = nil
				pill = nil
			end
			if show or opened then
				local balance = data.currencies[id]
				local accent = Theme.currencyColor(id, stats.essenceTier)
				local rateText = ""
				if id == "essence" and stats.spawnInterval > 0 then
					rateText = "+"
						.. BigNum.format(
							BigNum.mulNum(
								stats.essenceValue,
								stats.spawnAmount / stats.spawnInterval
							)
						)
						.. "/s"
				end
				if pill then
					pill.set(balance, accent, rateText, data.settings.reducedEffects)
				end
				if opened then
					allPills[id].set(balance, accent, "", data.settings.reducedEffects)
				end
			end
		end
	end

	local function drawerPosition(offset: number): UDim2
		return UDim2.new(0.015, wallet.AbsoluteSize.X + 9 + offset, 0.15, 0)
	end

	local plus: Icons.Icon? = nil
	local minus: Icons.Icon? = nil
	local function toggle()
		opened = not opened
		if plus and minus then
			plus.root.Visible = not opened
			minus.root.Visible = opened
		end
		if motion then
			motion:Cancel()
		end
		if not opened then
			group.Visible = false
			return
		end
		paint()
		group.Visible = true
		local reduced = Theme.reduced()
		group.Position = drawerPosition(if reduced then 0 else -18)
		group.GroupTransparency = if reduced then 0 else 1
		if not reduced then
			motion = Theme.tween(
				group,
				Theme.soft,
				{ Position = drawerPosition(0), GroupTransparency = 0 }
			)
		end
	end

	local toggleButton = Button.new(
		wallet,
		"",
		UDim2.fromScale(0.43, 0.17),
		UDim2.fromScale(0, 0),
		Theme.rare,
		toggle
	)
	toggleButton.root.Name = "ToggleCurrencies"
	toggleButton.root.LayoutOrder = #Config.Currencies + 1
	Gui.aspect(toggleButton.root, 2.5)
	plus = Icons.new(
		toggleButton.face,
		"plus",
		UDim2.fromScale(0.74, 0.80),
		UDim2.fromScale(0.13, 0.10),
		Theme.text
	)
	local minusIcon = Icons.new(
		toggleButton.face,
		"minus",
		UDim2.fromScale(0.74, 0.80),
		UDim2.fromScale(0.13, 0.10),
		Theme.text
	)
	minusIcon.root.Visible = false
	minus = minusIcon
	local exit = Button.new(
		drawer,
		"",
		UDim2.fromScale(0.16, 0.12),
		UDim2.fromScale(0.80, 0.035),
		Theme.rare,
		toggle
	)
	Icons.new(
		exit.face,
		"close",
		UDim2.fromScale(0.76, 0.77),
		UDim2.fromScale(0.12, 0.115),
		Theme.text
	)
	local scope = Scope.new(group)
	local function resizeRows()
		local height = math.clamp(scroll.AbsoluteWindowSize.X / 4.85, 32, 67)
		for _, pill in allPills do
			pill.root.Size = UDim2.new(1, -6, 0, height)
		end
	end
	scope.add(scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(resizeRows))
	resizeRows()
	scope.add(wallet:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if motion then
			motion:Cancel()
		end
		group.GroupTransparency = 0
		group.Position = drawerPosition(0)
	end))
	scope.onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)

	return function(snapshot, zone)
		state, zoneId = snapshot, zone
		paint()
	end
end

return HudWallet
