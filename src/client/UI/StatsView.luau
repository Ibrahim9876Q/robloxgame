--!strict
-- Refs 10–11 and capture-07, measured at 1920×1080:
-- Header ~940×62 at y=225. Body ~936×500 at y=302. Profile ~300×473,
-- two right-hand groups ~602 wide, separated by a ~406×12 ornate divider.
-- Profile insets 14 px, avatar 129×126 with a 9 px RGB(35,64,64) frame.
-- Tiles ~180×74 with 11 px gaps. Stops at 0/.43/.52/1, purple
-- RGB(68,16,80)/(25,0,35)/(92,36,111)/(109,59,112), blue (15,50,80)→(54,147,154).
-- Currency cards ~276×77, 10 px gaps; pin buttons ~119×36, RGB(166,52,60)→(119,14,18)
-- →(61,6,10). Warm black surround RGB(11,13,0), 1–2 px borders, 2 px corners.
-- Montserrat heavy italic with 2 px dark stroke; secondary lines use bold.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local Kit = require(script.Parent.Kit)
local MenuView = require(script.Parent.MenuView)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
local Counter = require(script.Parent.Components.Counter)
local Scope = require(script.Parent.Scope)

type Snapshot = Types.ClientState
type Tile = { title: string, color: Color3, value: (Snapshot) -> Types.BigNum? }
type ProfileLine = { color: Color3, value: (Snapshot, Player) -> string }

local rgb = Color3.fromRGB
local scale = UDim2.fromScale
local WHITE = rgb(255, 255, 255)
local BORDER = rgb(91, 77, 37)
local INK = rgb(11, 13, 4)
local PURPLE = rgb(158, 69, 190)
local RED = rgb(175, 37, 46)

-- stylua: ignore start
local tiles: { Tile } = {
	{ title = "RUNES OPENED", color = PURPLE, value = function(s) return BigNum.new(s.data.runesOpenedTotal) end },
	{ title = "RUNES (NO BULK)", color = PURPLE, value = function(s) return BigNum.new(s.data.counters.runesOpenedNoBulk or 0) end },
	{ title = "ESSENCE COLLECTED", color = rgb(72, 153, 210), value = function(s) return s.data.essenceLifetime end },
	{ title = "ROBUX SPENT", color = rgb(193, 155, 43), value = function()
		local spent = Players.LocalPlayer:GetAttribute("RobuxSpent")
		return BigNum.new(if typeof(spent) == "number" then spent else 0)
	end },
	{ title = "TIME PLAYED", color = rgb(104, 180, 59), value = function() return nil end },
	{ title = "ASCENSIONS", color = rgb(205, 78, 158), value = function(s) return BigNum.new(s.data.ascensions) end },
}

local profileLines: { ProfileLine } = {
	{ color = rgb(129, 226, 94), value = function(s) return "x" .. BigNum.format(s.stats.runeLuck) .. " RUNE LUCK" end },
	{ color = rgb(231, 112, 222), value = function(s) return "+" .. BigNum.format(s.stats.runeBulk) .. " RUNE BULK" end },
	{ color = rgb(110, 224, 218), value = function(s) return BigNum.format(1 / s.stats.runeInterval) .. "/s RUNE SPEED" end },
	{ color = rgb(238, 93, 100), value = function(_, player)
		local bonus = player:GetAttribute("RuneCloneBonus")
		return "+" .. BigNum.format(if typeof(bonus) == "number" then bonus else 0) .. " RUNE CLONE"
	end },
	{ color = rgb(232, 249, 251), value = function(s) return "x" .. BigNum.format(s.stats.titleLuck) .. " TITLE LUCK" end },
	{ color = rgb(103, 166, 255), value = function(s) return BigNum.format(s.stats.runeBulk / s.stats.runeInterval) .. " RPS" end },
}
-- stylua: ignore end

local currencyStats: { [Types.CurrencyId]: Types.StatId } = {
	essence = "essenceMult",
	shards = "shardMult",
	runeDust = "runeDustMult",
	energy = "energyMult",
	aether = "aetherMult",
	stardust = "stardustMult",
	moonstone = "moonstoneMult",
	nebulaGas = "nebulaMult",
	cometShards = "cometMult",
	solarFlux = "solarMult",
	voidMatter = "voidMult",
	starlight = "starlightMult",
	quasarCores = "quasarMult",
}

local thumbnail: string? = nil
local function profile(parent: Frame): (Snapshot) -> ()
	local panel = Kit.panel(parent, {
		size = scale(0.309, 0.956),
		position = scale(0.014, 0.022),
		border = BORDER:Lerp(INK, 0.35),
		fill = INK,
	})
	panel.Name = "Profile"
	local player = Players.LocalPlayer
	Kit.text(panel, player.DisplayName, {
		size = scale(0.94, 0.083),
		position = scale(0.03, 0.009),
		textSize = 30,
	})
	local username = Kit.text(panel, "@" .. player.Name, {
		size = scale(0.94, 0.058),
		position = scale(0.03, 0.089),
		textSize = 19,
	})
	username.FontFace = Kit.font("Bold")

	local avatar = Kit.panel(panel, {
		size = scale(0.44, 0.286),
		position = scale(0.5, 0.182),
		border = rgb(31, 53, 52),
		fill = rgb(54, 96, 96),
	})
	avatar.AnchorPoint = Vector2.new(0.5, 0)
	avatar.BackgroundTransparency = 0
	Gui.square(avatar)
	local image = Instance.new("ImageLabel")
	image.Name = "PlayerHeadshot"
	image.BackgroundColor3 = rgb(21, 47, 52)
	image.BorderSizePixel = 0
	image.Size = scale(0.86, 0.86)
	image.Position = scale(0.07, 0.07)
	image.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	image.Parent = avatar
	if thumbnail then
		image.Image = thumbnail
	else
		task.spawn(function()
			local ok, url, ready = pcall(function()
				return Players:GetUserThumbnailAsync(
					player.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size150x150
				)
			end)
			if ok and ready then
				thumbnail = url
				if image.Parent then
					image.Image = url
				end
			end
		end)
	end

	local joined = os.date("!%Y-%m-%d", os.time() - player.AccountAge * 86400)
	Kit.text(panel, "JOINED " .. tostring(joined), {
		size = scale(0.94, 0.062),
		position = scale(0.03, 0.498),
		colors = { rgb(172, 245, 247), rgb(77, 155, 167) },
		textSize = 21,
	})
	Kit.divider(panel, {
		width = UDim.new(0.82, 0),
		position = scale(0.5, 0.585),
		color = BORDER:Lerp(INK, 0.35),
	})
	local labels: { TextLabel } = {}
	for index, line in profileLines do
		local label = Kit.text(panel, "", {
			size = scale(0.96, 0.052),
			position = scale(0.02, 0.616 + (index - 1) * 0.056),
			colors = { line.color:Lerp(WHITE, 0.16), line.color },
			textSize = 19,
		})
		label.FontFace = Kit.font("Bold")
		labels[index] = label
	end
	return function(state)
		for index, line in profileLines do
			labels[index].Text = line.value(state, player)
		end
	end
end

local function timePlayed(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format(
		"%dh %02dm %02ds",
		math.floor(seconds / 3600),
		math.floor(seconds / 60) % 60,
		seconds % 60
	)
end

local function statTiles(parent: Frame): (Snapshot) -> ()
	local board = Kit.panel(parent, {
		size = scale(0.645, 0.37),
		position = scale(0.339, 0.022),
		border = BORDER,
		fill = INK,
	})
	local setters: { (Snapshot) -> () } = {}
	for index, tile in tiles do
		local color = tile.color
		local column, row = (index - 1) % 3, math.floor((index - 1) / 3)
		local card = Kit.panel(board, {
			size = scale(0.303, 0.418),
			position = scale(0.018 + column * 0.321, 0.055 + row * 0.473),
			border = color:Lerp(INK, 0.5),
			fill = WHITE,
		})
		card.Name = tile.title
		card.BackgroundTransparency = 0
		local gradient = Gui.gradient(card, color, color, 90)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color:Lerp(INK, 0.52)),
			ColorSequenceKeypoint.new(0.43, color:Lerp(INK, 0.8)),
			ColorSequenceKeypoint.new(0.52, color:Lerp(INK, 0.38)),
			ColorSequenceKeypoint.new(1, color:Lerp(WHITE, 0.07)),
		})
		local facet = Gui.frame(card, "DiagonalGloss", scale(1, 1))
		facet.BackgroundColor3 = WHITE
		local shine = Gui.gradient(facet, WHITE, WHITE, 34)
		shine.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(0.34, 1),
			NumberSequenceKeypoint.new(0.35, 0.92),
			NumberSequenceKeypoint.new(0.68, 1),
			NumberSequenceKeypoint.new(0.69, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		})
		Kit.text(card, tile.title, {
			size = scale(0.96, 0.4),
			position = scale(0.02, 0.039),
			textSize = 19,
			stroke = 2,
		})
		local value = Kit.text(card, "", {
			size = scale(0.89, 0.5),
			position = scale(0.055, 0.45),
			textSize = 27,
			stroke = 2,
		})
		if tile.title == "ROBUX SPENT" then
			local emblem = Gui.frame(card, "Robux", scale(0.18, 0.4), scale(0.34, 0.51))
			local draw = Kit.icon("robux")
			if typeof(draw) == "function" then
				draw(emblem)
			end
			value.Position = scale(0.51, 0.45)
			value.Size = scale(0.47, 0.5)
			value.TextXAlignment = Enum.TextXAlignment.Left
		end
		if index == 5 then
			setters[index] = function(state)
				value.Text = timePlayed(state.data.playTime)
			end
		else
			local setNumber: ((Types.BigNum, boolean?) -> ())? = nil
			setters[index] = function(state)
				local amount = tile.value(state)
				if amount == nil then
					value.Text = "—"
				elseif setNumber then
					setNumber(amount, state.data.settings.reducedEffects)
				else
					setNumber = Counter.bind(value, amount)
				end
			end
		end
	end
	return function(state)
		for _, setValue in setters do
			setValue(state)
		end
	end
end

local function currencyRows(parent: Frame): (Snapshot) -> ()
	local panel = Kit.panel(parent, {
		size = scale(0.645, 0.49),
		position = scale(0.339, 0.488),
		border = BORDER,
		fill = INK,
	})
	local scroll = Gui.scroll(panel, scale(0.978, 0.925), scale(0.011, 0.038))
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = BORDER:Lerp(WHITE, 0.22)
	scroll.Selectable = false
	local rowCount = math.ceil(#Config.Currencies / 2)
	local visibleRows = 2.65
	scroll.CanvasSize = scale(1, rowCount / visibleRows)
	local setters: { (Snapshot) -> () } = {}
	local lastRequest = -math.huge
	for index, currency in Config.Currencies do
		local color = Kit.colors[currency.id] or currency.color
		local card = Kit.panel(scroll, {
			size = scale(0.488, 0.9 / rowCount),
			position = scale(
				(index - 1) % 2 * 0.502 + 0.004,
				math.floor((index - 1) / 2) / rowCount
			),
			fill = color:Lerp(INK, 0.94),
			border = color:Lerp(INK, 0.76),
		})
		card.Name = currency.id
		Kit.text(card, currency.name:upper(), {
			size = scale(0.55, 0.33),
			position = scale(0.035, 0.23),
			textSize = 19,
			align = Enum.TextXAlignment.Left,
		})
		local amount = Kit.text(card, "", {
			size = scale(0.55, 0.27),
			position = scale(0.035, 0.5),
			colors = { color:Lerp(WHITE, 0.25), color },
			textSize = 16,
			align = Enum.TextXAlignment.Left,
		})
		local pinned = false
		local pin = Instance.new("TextButton")
		pin.Name = "PinCurrency"
		pin.Text = ""
		pin.AutoButtonColor = false
		pin.Size = scale(0.425, 1)
		pin.Position = scale(0.522, 0)
		pin.BackgroundTransparency = 1
		pin.Parent = card
		local face = Gui.frame(pin, "Gloss", scale(1, 0.48), scale(0, 0.26))
		face.BackgroundColor3 = WHITE
		Gui.corner(face, 2)
		Gui.stroke(face, rgb(86, 12, 22), 1)
		local gradient = Gui.gradient(face, RED, rgb(61, 6, 10), 76)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(237, 131, 136)),
			ColorSequenceKeypoint.new(0.47, RED),
			ColorSequenceKeypoint.new(0.51, rgb(103, 13, 22)),
			ColorSequenceKeypoint.new(1, rgb(180, 52, 57)),
		})
		local caption = Kit.text(face, "PIN", {
			size = scale(0.96, 0.89),
			position = scale(0.02, 0.054),
			colors = { WHITE, rgb(198, 220, 199) },
			textSize = 19,
			stroke = 2,
		})
		local pop = Gui.scale(pin)
		local scope = Scope.new(pin)
		local reduced = false
		scope.add(pin.Activated:Connect(function()
			local now = os.clock()
			if now - lastRequest < 0.2 then
				return
			end
			lastRequest = now
			Button.playClick()
			if not reduced then
				pop.Scale = 0.92
				TweenService:Create(pop, TweenInfo.new(0.18, Enum.EasingStyle.Back), {
					Scale = 1,
				}):Play()
			end
			Net.event("PinCurrency"):FireServer(currency.id, not pinned)
		end))
		setters[index] = function(state)
			local pins = state.data.pinnedCurrencies
			pinned = pins ~= nil and pins[currency.id] == true
			reduced = state.data.settings.reducedEffects
			caption.Text = if pinned then "UNPIN" else "PIN"
			amount.Text = "x"
				.. BigNum.format(state.stats.multipliers[currencyStats[currency.id]] or 1)
		end
	end
	return function(state)
		for _, setRow in setters do
			setRow(state)
		end
	end
end

local function build(parent: Frame): (Snapshot) -> ()
	-- The profile and two boards supply their own padding inside the Kit window.
	local body = if parent.Name == "Content" then scale(1 / 0.967, 1 / 0.936) else scale(1, 1)
	local root = Gui.frame(parent, "Stats", body, scale(0.5, 0.5))
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	local aspect = Gui.aspect(root, 936 / 500)
	local function resize()
		local size = parent.AbsoluteSize
		aspect.AspectRatio = if size.Y < 300 and size.X > size.Y * 2 then 2.26 else 936 / 500
	end
	Scope.new(root).add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	local setProfile = profile(root)
	local setTiles = statTiles(root)
	local setRows = currencyRows(root)
	Kit.divider(root, {
		width = UDim.new(0.53, 0),
		position = scale(0.662, 0.433),
		color = BORDER,
	})
	return function(state)
		setProfile(state)
		setTiles(state)
		setRows(state)
	end
end

return MenuView.new("Stats", "stats", Kit.colors.stats, build)
