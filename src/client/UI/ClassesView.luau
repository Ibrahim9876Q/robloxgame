--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local Theme = require(script.Parent.Theme)
local Scope = require(script.Parent.Scope)
local Icons = require(script.Parent.Icons)
local Milestone = require(script.Parent.Milestone)
local Gui = require(script.Parent.Components.Gui)
local Button = require(script.Parent.Components.Button)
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
	local card = Gui.tintedSlab(
		parent,
		class.id,
		UDim2.fromScale(1, 1),
		UDim2.fromScale(0, 0),
		class.primary,
		false
	)
	card.LayoutOrder = class.order
	local preview =
		Gui.frame(card, "AuraPreview", UDim2.fromScale(0.22, 0.52), UDim2.fromScale(0.045, 0.06))
	Gui.aspect(preview, 1)
	preview.BackgroundColor3 = Theme.text
	Gui.corner(preview, 15)
	Gui.gradient(preview, class.primary:Lerp(Theme.ink, 0.52), class.secondary, 35)
	Gui.stroke(preview, class.primary, 1.5, 0.29)
	Icons.new(
		preview,
		motifs[class.id],
		UDim2.fromScale(0.82, 0.82),
		UDim2.fromScale(0.09, 0.09),
		Theme.readable(class.primary)
	)
	local name = Gui.left(
		Gui.text(
			card,
			class.name,
			UDim2.fromScale(0.67, 0.22),
			UDim2.fromScale(0.29, 0.065),
			24,
			true
		)
	)
	name.TextColor3 = Theme.readable(class.primary)
	Gui.left(
		Gui.text(
			card,
			class.description,
			UDim2.fromScale(0.67, 0.18),
			UDim2.fromScale(0.29, 0.29),
			18
		)
	)
	local requirement = Gui.left(
		Gui.text(
			card,
			class.requirement.label,
			UDim2.fromScale(0.91, 0.15),
			UDim2.fromScale(0.045, 0.55),
			14
		)
	)
	requirement.TextColor3 = Theme.muted
	local progress =
		ProgressBar.new(card, UDim2.fromScale(0.52, 0.19), UDim2.fromScale(0.045, 0.744))
	local choose = Button.new(
		card,
		"SELECT",
		UDim2.fromScale(0.36, 0.21),
		UDim2.fromScale(0.59, 0.73),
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
		requirement.Text = if class.requirement.kind == "free"
			then "Available from the start"
			else class.requirement.label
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
	local info = Gui.left(
		Gui.text(
			parent,
			"Choose your aura style and passive bonus.",
			UDim2.fromScale(0.96, 0.10),
			UDim2.fromScale(0.02, 0),
			18
		)
	)
	info.TextColor3 = Theme.muted
	local scroller = Gui.scroll(parent, UDim2.fromScale(1, 0.885), UDim2.fromScale(0, 0.108))
	Gui.padding(scroller, 6, 6)
	local grid = Gui.grid(scroller, 2, 166, 12)
	local scope = Scope.new(parent)
	local function resize()
		local columns = if parent.AbsoluteSize.X >= 280 then 2 else 1
		grid.FillDirectionMaxCells = columns
		grid.CellSize = UDim2.new(1 / columns, -12, 0, 156)
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	resize()
	local updates = {}
	for _, class in Config.Classes do
		table.insert(updates, buildCard(scroller, class))
	end
	return function(state)
		for _, update in updates do
			update(state)
		end
	end
end

return ClassesView
