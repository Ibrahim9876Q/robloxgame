--!strict
-- Refs 06–09 + capture-04/06 at 1920x1080: cards ~251x354 px, gaps ~16 px.
-- Name / [ Basic ] / count at 4% / 11% / 18% of card height; divider at 29%.
-- Boosts start at 33% with ~20 px line spacing. Watermark ~92x105 px at 47%;
-- chance sits in the bottom 10%. Corners 2 px, rarity border 2 px at ~65% fade.
-- Sampled rarity fills RGB (6,21,2), (3,12,21), (12,1,17). Gradient top→bottom
-- uses 0% near-black tinted fill, 100% deep black. Lettering: white→(205,209,217),
-- or rarity/stat tint lifted 26% toward white→the tint, with 1.5–2 px black strokes.

local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Counter = require(script.Parent.Components.Counter)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)
local Milestone = require(script.Parent.Milestone)
local Scope = require(script.Parent.Scope)
local StatNames = require(script.Parent.StatNames)

local Cards = {}
local CARD_ASPECT = 210 / 294
local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(2, 2, 5)
local GRAY = Color3.fromRGB(149, 150, 155)
local STAT_COLORS: { [string]: Color3 } = {
	essenceMult = Color3.fromRGB(153, 221, 246),
	shardMult = Color3.fromRGB(246, 132, 212),
	runeLuck = Color3.fromRGB(139, 243, 38),
	runeBulk = Color3.fromRGB(213, 99, 240),
	runeSpeed = Color3.fromRGB(252, 75, 104),
	titleLuck = Color3.fromRGB(148, 233, 124),
	spawnSpeed = Color3.fromRGB(153, 169, 255),
	collectRange = Color3.fromRGB(186, 229, 152),
	aetherMult = Kit.colors.aether,
	cometMult = Kit.colors.cometShards,
	energyMult = Kit.colors.energy,
	galaxyFeedMult = Kit.colors.stardust,
	moonstoneMult = Kit.colors.moonstone,
	nebulaMult = Kit.colors.nebulaGas,
	quasarMult = Kit.colors.quasarCores,
	runeDustMult = Kit.colors.runeDust,
	solarMult = Kit.colors.solarFlux,
	starCapacity = Kit.colors.stardust,
	stardustMult = Kit.colors.stardust,
	starlightMult = Kit.colors.starlight,
	starSpawnSpeed = Kit.colors.stardust,
	voidMult = Kit.colors.voidMatter,
}

local function label(
	parent: Frame,
	value: string,
	y: number,
	h: number,
	color: Color3,
	max: number
): TextLabel
	return Kit.text(parent, value, {
		size = UDim2.fromScale(0.94, h),
		position = UDim2.fromScale(0.03, y),
		colors = { color:Lerp(WHITE, 0.26), color },
		stroke = if max >= 20 then 2 else 1.5,
		textSize = max,
	})
end

local function panel(parent: Instance, size: UDim2, pos: UDim2, color: Color3): Frame
	local root = Kit.panel(parent, { size = size, position = pos, border = color, fill = WHITE })
	root.BackgroundTransparency = 0.10
	Gui.gradient(root, BLACK:Lerp(color, 0.10), BLACK:Lerp(color, 0.045))
	local border = root:FindFirstChildOfClass("UIStroke")
	if border then
		border.Thickness = 2
		border.Transparency = 0.66
	end
	local corner = root:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, 2)
	end
	return root
end

local function divider(root: Frame, color: Color3, y: number)
	Kit.divider(root, {
		width = UDim.new(0.82, 0),
		position = UDim2.fromScale(0.5, y),
		color = color:Lerp(BLACK, 0.70),
	})
end

local function watermark(root: Frame, color: Color3)
	local glyph =
		Gui.frame(root, "RuneWatermark", UDim2.fromScale(0.44, 0.33), UDim2.fromScale(0.28, 0.46))
	Gui.aspect(glyph, 0.88)
	local icon = Kit.icon("runes")
	if type(icon) == "string" then
		local image = Instance.new("ImageLabel")
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.Image = icon
		image.ImageColor3 = color
		image.ImageTransparency = 0.94
		image.ScaleType = Enum.ScaleType.Fit
		image.Parent = glyph
	else
		local art = icon(glyph)
		for _, item in art:GetDescendants() do
			if item:IsA("GuiObject") and item.BackgroundTransparency < 1 then
				item.BackgroundTransparency = if item.BackgroundColor3 == Kit.colors.black
					then 1
					else 0.94
				item.BackgroundColor3 = color
			elseif item:IsA("UIStroke") then
				item.Transparency = 0.96
			end
		end
		if art:IsA("GuiObject") then
			art.BackgroundTransparency = 1
		end
	end
end

-- The shallower phone window needs wider cards to keep long boost names legible.
function Cards.fit(parent: GuiObject, owner: GuiObject?)
	local scope = Scope.new(owner or parent)
	local function resize()
		local size = parent.AbsoluteSize
		if size.Y <= 0 then
			return
		end
		local aspect = if size.Y < 200
			then math.clamp(size.X * 0.245 / (size.Y * 0.95), CARD_ASPECT, 1.12)
			else CARD_ASPECT
		for _, child in parent:GetChildren() do
			local constraint = child:FindFirstChildOfClass("UIAspectRatioConstraint")
			if constraint then
				constraint.AspectRatio = aspect
			end
		end
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
end

function Cards.rune(
	parent: ScrollingFrame,
	def: Types.RuneDef,
	index: number
): (number, number, boolean, boolean) -> ()
	local tier = Catalog.tiers[Catalog.tier(def)]
	local color = Kit.colors[string.lower(tier.name)] or def.color
	local root = panel(parent, UDim2.fromScale(0.294, 0.95), UDim2.fromScale(0, 0), color)
	root.Name = def.id
	root.LayoutOrder = index
	Gui.aspect(root, CARD_ASPECT)
	watermark(root, color)
	local name = label(root, "???", 0.022, 0.078, color, 25)
	local rarity = label(root, "[ Basic ]", 0.10, 0.058, GRAY, 19)
	rarity.FontFace = Kit.font("Bold")
	local count = label(root, "", 0.165, 0.093, WHITE, 27)
	local tweenCount = Counter.bind(count, BigNum.zero())
	divider(root, color:Lerp(WHITE, 0.36), 0.288)
	local boostLabels: { TextLabel } = {}
	for order, boost in def.boosts do
		local statColor = STAT_COLORS[boost.stat] or WHITE
		boostLabels[order] = label(root, "", 0.326 + (order - 1) * 0.059, 0.063, statColor, 18)
	end
	local chance = label(root, "", 0.895, 0.094, WHITE, 28)
	local lastCount: number? = nil
	local lastChance: number? = nil
	local lastAvailable: boolean? = nil
	local lastReduced = false
	return function(owned, probability, available, reduced)
		if lastCount ~= owned or lastAvailable ~= available then
			tweenCount(BigNum.new(owned), reduced or lastCount == nil)
			lastCount, lastAvailable = owned, available
			local discovered = owned > 0
			name.Text = if discovered then string.upper(def.name) else "???"
			rarity.Text = if available or discovered then "[ Basic ]" else "[ Milestone ]"
			for order, boost in def.boosts do
				local boostLabel = boostLabels[order]
				boostLabel.Visible = discovered
				if discovered then
					local magnitude = Formulas.runeBoost(def, boost, owned)
					local capped = Formulas.runeBoostCapped(def, boost, owned)
					boostLabel.Text = (if boost.kind == "add" then "+" else "x")
						.. BigNum.format(magnitude)
						.. " "
						.. string.upper(StatNames[boost.stat])
						.. (if capped then " [MAX]" else "")
				end
			end
		elseif reduced and not lastReduced then
			tweenCount(BigNum.new(owned), true)
		end
		lastReduced = reduced
		if lastChance ~= probability then
			lastChance = probability
			chance.Text = Catalog.chance(probability)
		end
	end
end

function Cards.locked(parent: Frame, altar: Types.RuneAltarDef): (Types.ClientState) -> ()
	local root =
		panel(parent, UDim2.fromScale(0.294, 0.95), UDim2.fromScale(0.5, 0.02), altar.color)
	root.Name = "AltarRequirement"
	root.AnchorPoint = Vector2.new(0.5, 0)
	Gui.aspect(root, CARD_ASPECT)
	watermark(root, altar.color)
	label(root, string.upper(altar.name), 0.022, 0.078, altar.color, 25)
	label(root, "[ Locked ]", 0.10, 0.058, GRAY, 19).FontFace = Kit.font("Bold")
	divider(root, altar.color:Lerp(WHITE, 0.36), 0.288)
	label(root, string.upper(Milestone.label(altar.requirement)), 0.33, 0.13, altar.color, 20)
	local progress = label(root, "", 0.88, 0.10, WHITE, 22)
	Cards.fit(parent, root)
	return function(state)
		local _, text = Milestone.read(state.data, altar.requirement)
		if progress.Text ~= text then
			progress.Text = text
		end
	end
end

return Cards
