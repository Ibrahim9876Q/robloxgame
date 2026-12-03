--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)
local Config = require(ReplicatedStorage.Shared.Config)
local Gui = require(script.Parent.Components.Gui)
local UpgradeCard = require(script.Parent.Components.UpgradeCard)

local UpgradeView = {}

function UpgradeView.new(
	parent: Instance,
	id: Types.UpgradeBoardId,
	columns: number,
	height: number,
	size: UDim2,
	position: UDim2
): (Types.ClientState) -> ()
	local scroll = Gui.scroll(parent, size, position)
	Gui.padding(scroll, 8, 7)
	Gui.grid(scroll, columns, height, 12)
	local cards: { (Types.ClientState) -> () } = {}
	for _, def in Config.Upgrades do
		if def.board == id then
			table.insert(cards, UpgradeCard.new(scroll, def))
		end
	end

	return function(state)
		for _, update in cards do
			update(state)
		end
	end
end

return UpgradeView
