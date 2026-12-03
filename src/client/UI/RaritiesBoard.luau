--!strict
-- Ref 21 normalized to a 1920x1080 view: outer silhouette ~750x415 px
-- (about 1.8:1), title ~225x43 px, top inset ~24 px. Cards ~228x182 px,
-- centered at 24% and 80% of board width, top at 29%. White arrow ~88x58 px.
-- Border flares: cyan RGB (51,240,244)→dim teal (18,53,53)→cyan, 2 px
-- outer stroke and a 1 px inner line. Corners ~3 px. Cards use RGB (19,16,13)
-- translucent fill and ~2 px gold gradient rims (140,66,13)→(255,242,32).
-- Title gradient (216,255,240)→(97,227,188), text strokes ~1.5–2.5 px.
-- Luck / speed / bulk are stacked, centered below the cards.

local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Formulas = require(Shared.Formulas)
local Types = require(Shared.Types)
local Catalog = require(script.Parent.RuneCatalog)
local Gui = require(script.Parent.Components.Gui)
local Kit = require(script.Parent.Kit)

local RaritiesBoard = {}
local WHITE = Color3.fromRGB(255, 255, 249)
local AQUA = Color3.fromRGB(51, 240, 244)
local MINT = Color3.fromRGB(97, 227, 188)
local GOLD = Color3.fromRGB(255, 242, 32)
local LUCK = Color3.fromRGB(110, 235, 57)
local SPEED = Color3.fromRGB(62, 195, 240)
local BULK = Color3.fromRGB(216, 102, 239)
local ESSENCE = Color3.fromRGB(151, 221, 242)
local BOARD_ASPECT = 1.79

local function layer(parent: Frame, name: string): Frame
	local frame = Gui.frame(parent, name, UDim2.fromScale(0.982, 0.974), UDim2.fromScale(0.5, 0.5))
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	Gui.aspect(frame, BOARD_ASPECT)
	return frame
end

local function text(
	parent: Frame,
	value: string,
	y: number,
	height: number,
	color: Color3,
	stroke: number?
): TextLabel
	return Kit.text(parent, value, {
		size = UDim2.fromScale(0.96, height),
		position = UDim2.fromScale(0.02, y),
		colors = { color:Lerp(WHITE, 0.47), color },
		stroke = stroke or 2,
		textSize = 134,
	})
end

local function edge(border: UIStroke, strength: number)
	local flare = Gui.gradient(border, AQUA, AQUA)
	flare.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, strength),
		NumberSequenceKeypoint.new(0.23, 0.93),
		NumberSequenceKeypoint.new(0.73, 0.93),
		NumberSequenceKeypoint.new(1, strength),
	})
end

local function backdrop(parent: Frame)
	local root = layer(parent, "RaritiesBackdrop")
	local outer = Kit.panel(root, {
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0, 0),
		border = WHITE,
		fill = Color3.fromRGB(10, 18, 17),
	})
	outer.BackgroundTransparency = 0.88
	local border = outer:FindFirstChildOfClass("UIStroke")
	if border then
		border.Thickness = 3
		border.Transparency = 0
		edge(border, 0.08)
	end
	local halo = Gui.frame(
		outer,
		"InnerBorder",
		UDim2.fromScale(0.976, 0.956),
		UDim2.fromScale(0.012, 0.022)
	)
	Gui.corner(halo, 2)
	edge(Gui.stroke(halo, WHITE, 1.5), 0.35)
	local title = text(outer, "RARITIES", 0.032, 0.147, MINT, 2.5)
	title.FontFace = Kit.font("Heavy")
end

local function card(parent: Frame, heading: string, x: number): (Types.TitleDef?, number?) -> ()
	local root = Kit.panel(parent, {
		size = UDim2.fromScale(0.315, 0.45),
		position = UDim2.fromScale(x, 0.294),
		border = WHITE,
		fill = Color3.fromRGB(19, 16, 13),
	})
	root.Name = heading
	root.BackgroundTransparency = 0.22
	root.AnchorPoint = Vector2.new(0.5, 0)
	local border = root:FindFirstChildOfClass("UIStroke")
	if border then
		border.Thickness = 2.5
		border.Transparency = 0.03
		Gui.gradient(border, Color3.fromRGB(140, 66, 13), GOLD)
	end
	text(root, heading, 0.051, 0.112, WHITE)
	local name = text(root, "", 0.167, 0.152, WHITE, 2.3)
	local tint = name:FindFirstChildOfClass("UIGradient") or Gui.gradient(name, WHITE, WHITE)
	local odds = text(root, "", 0.326, 0.13, MINT, 1.65)
	local reward = text(root, "", 0.462, 0.122, ESSENCE, 1.65)
	return function(def, rank)
		if def and rank then
			name.Text = string.format("%s [#%d]", def.name, rank)
			tint.Color = ColorSequence.new(
				def.primary:Lerp(WHITE, 0.31),
				def.primary:Lerp(def.secondary, 0.18)
			)
			odds.Text = Catalog.odds(def.chance)
			reward.Text = "x" .. BigNum.format(def.essenceMult) .. " Essence"
		else
			name.Text = if heading == "CURRENT" then "No title yet" else "Highest rank reached"
			tint.Color = ColorSequence.new(WHITE)
			odds.Text = ""
			reward.Text = ""
		end
	end
end

local function write(label: TextLabel, value: string)
	if label.Text ~= value then
		label.Text = value
	end
end

function RaritiesBoard.new(parent: Frame, background: Frame?): (Types.ClientState) -> ()
	backdrop(background or parent)
	local root = layer(parent, "RaritiesContent")
	local current = card(root, "CURRENT", 0.239)
	local nextTitle = card(root, "NEXT", 0.796)
	Kit.text(root, "➜", {
		size = UDim2.fromScale(0.16, 0.24),
		position = UDim2.fromScale(0.438, 0.405),
		stroke = 0,
		textSize = 180,
	}).FontFace =
		Font.fromEnum(Enum.Font.GothamBlack)
	local luck = text(root, "", 0.804, 0.066, LUCK)
	local speed = text(root, "", 0.869, 0.059, SPEED)
	-- TitleService awards one title per roll.
	text(root, "1 Bulk", 0.928, 0.058, BULK)
	local lastRank: number? = nil
	return function(state)
		if state.data.bestTitleRank ~= lastRank then
			local ranks = Formulas.rarityBoard(state.data)
			lastRank = ranks.currentRank
			current(ranks.current, ranks.currentRank)
			nextTitle(ranks.next, ranks.nextRank)
		end
		write(luck, "x" .. BigNum.format(state.stats.titleLuck) .. " Luck")
		write(speed, BigNum.format(1 / state.stats.titleRollCooldown) .. "/s Speed")
	end
end

return RaritiesBoard
