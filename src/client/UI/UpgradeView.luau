--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Gui = require(script.Parent.Components.Gui)
local UpgradeCard = require(script.Parent.Components.UpgradeCard)
local Feedback = require(script.Parent.UpgradeFeedback)
local Scope = require(script.Parent.Scope)

local UpgradeView = {}

function UpgradeView.new(
	parent: Frame,
	id: Types.UpgradeBoardId,
	world: boolean
): (Types.ClientState) -> ()
	local size, origin = UDim2.fromScale(1, 1), UDim2.fromScale(0, 0)
	local container: GuiObject
	if world then
		container = Gui.frame(parent, "UpgradeWall", size, origin)
		Gui.padding(container, 12, 7)
		local grid = Gui.grid(container, 3, 0, 16)
		grid.CellSize = UDim2.new(1 / 3, -12, 0.5, -12)
	else
		container = Gui.scroll(parent, size, origin)
		Gui.padding(container, 8, 7)
		Gui.grid(container, 2, 194, 12)
	end

	local cards: { [string]: UpgradeCard.Card } = {}
	for _, def in Config.Upgrades do
		if def.board == id then
			cards[def.id] = UpgradeCard.new(container, def, world)
		end
	end

	Scope.new(container).add(Feedback.confirmed:Connect(function(upgradeId, reduced)
		local card = cards[upgradeId]
		if card and container.Parent and parent.Visible then
			card.purchased(reduced)
		end
	end))

	return function(state)
		for _, card in cards do
			card.update(state)
		end
	end
end

return UpgradeView
