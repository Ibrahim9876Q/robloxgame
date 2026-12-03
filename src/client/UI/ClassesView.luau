--!strict
-- No dedicated Classes reference. Shop card proportions from refs 04–05:
-- gallery ~900 px wide, dark tinted cards with 1.5–2 px colored rim,
-- 3 px corners and ~12 px gaps. Amber/white italic at 18–24 px with
-- 2 px black strokes, compact glossy actions ~36 px high at 1080p.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local Kit = require(script.Parent.Kit)
local Controls = require(script.Parent.Kit.Controls)
local Glyphs = require(script.Parent.Kit.Glyphs)
local MenuView = require(script.Parent.MenuView)
local Milestone = require(script.Parent.Milestone)
local Gui = require(script.Parent.Components.Gui)
local ProgressBar = require(script.Parent.Components.ProgressBar)

local ClassesView = {}
local motifs: { [Types.ClassId]: string } = {
	wanderer = "essence",
	demon = "cometShards",
	arcanist = "runes",
	celestial = "galaxy",
	prism = "shards",
	solar = "solarFlux",
	abyssal = "voidMatter",
}

local function buildCard(parent: ScrollingFrame, class: Types.ClassDef): (Types.ClientState) -> ()
	local card = Kit.panel(parent, {
		size = UDim2.fromScale(1, 1),
		position = UDim2.fromScale(0, 0),
		border = class.primary,
		fill = Color3.fromRGB(12, 10, 14):Lerp(class.primary, 0.095),
	})
	card.Name = class.id
	card.LayoutOrder = class.order
	Glyphs.draw(
		card,
		motifs[class.id],
		UDim2.fromScale(0.20, 0.49),
		UDim2.fromScale(0.04, 0.073),
		Theme.readable(class.primary)
	)
	Kit.text(card, class.name, {
		size = UDim2.fromScale(0.68, 0.25),
		position = UDim2.fromScale(0.27, 0.06),
		textSize = 25,
		colors = { Theme.readable(class.primary), class.primary },
		align = Enum.TextXAlignment.Left,
	})
	local detail = Kit.text(card, class.description, {
		size = UDim2.fromScale(0.69, 0.22),
		position = UDim2.fromScale(0.27, 0.325),
		textSize = 17,
		align = Enum.TextXAlignment.Left,
	})
	detail.FontFace = Kit.font("Bold")
	Kit.divider(card, {
		width = UDim.new(0.9, 0),
		position = UDim2.fromScale(0.5, 0.56),
		color = class.primary:Lerp(Theme.ink, 0.55),
	})
	local requirement = Kit.text(
		card,
		if class.requirement.kind == "free"
			then "Available from the start"
			else class.requirement.label,
		{
			size = UDim2.fromScale(0.9, 0.16),
			position = UDim2.fromScale(0.05, 0.59),
			textSize = 15,
			align = Enum.TextXAlignment.Left,
		}
	)
	requirement.FontFace = Kit.font("Bold")
	local progress =
		ProgressBar.new(card, UDim2.fromScale(0.51, 0.16), UDim2.fromScale(0.046, 0.78))
	local choose = Controls.action(
		card,
		"SELECT",
		UDim2.fromScale(0.35, 0.20),
		UDim2.fromScale(0.60, 0.76),
		class.primary,
		function()
			Net.event("SelectClass"):FireServer(class.id)
		end,
		17
	)
	choose.setEnabled(false)
	return function(state)
		local unlocked = state.data.classes[class.id] == true or class.requirement.kind == "free"
		local selected = state.data.classId == class.id
		local fraction, text = Milestone.read(state.data, class.requirement)
		progress.label.Text = if unlocked then "UNLOCKED" else text
		progress.set(
			if unlocked then 1 else fraction,
			class.primary,
			class.secondary,
			state.data.settings.reducedEffects
		)
		choose.label.Text = if selected then "EQUIPPED" elseif unlocked then "SELECT" else "LOCKED"
		choose.setEnabled(unlocked and not selected)
	end
end

function ClassesView.new(parent: Frame): (Types.ClientState) -> ()
	local scroller = Gui.scroll(parent, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	Gui.padding(scroller, 4, 4)
	local grid = Gui.grid(scroller, 2, 166, 10)
	local scope = Scope.new(parent)
	local function resize()
		local columns = if parent.AbsoluteSize.X >= 270 then 2 else 1
		grid.FillDirectionMaxCells = columns
		grid.CellSize =
			UDim2.new(1 / columns, -10, 0, math.max(86, math.round(parent.AbsoluteSize.Y * 0.33)))
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	local updates: { (Types.ClientState) -> () } = {}
	for _, class in Config.Classes do
		table.insert(updates, buildCard(scroller, class))
	end
	return function(state)
		for _, update in updates do
			update(state)
		end
	end
end

local menu = MenuView.new("Classes", "classes", Kit.colors.classes, ClassesView.new)
ClassesView.open = menu.open
ClassesView.close = menu.close

return ClassesView
