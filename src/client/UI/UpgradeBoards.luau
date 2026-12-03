--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types)
local BigNum = require(ReplicatedStorage.Shared.Util.BigNum)
local Theme = require(script.Parent.Theme)

export type Board = {
	id: Types.UpgradeBoardId,
	anchor: string,
	name: string,
	tab: string,
	currency: Types.CurrencyId,
	zone: Types.ZoneId?,
}

local Boards = {}
Boards.list = {
	{
		id = "essence",
		anchor = "EssenceUpgrades",
		name = "Essence Upgrades",
		tab = "Essence",
		currency = "essence",
	},
	{
		id = "ascension",
		anchor = "AscensionUpgrades",
		name = "Ascension Upgrades",
		tab = "Ascension",
		currency = "shards",
	},
	{
		id = "rune",
		anchor = "RuneUpgrades",
		name = "Rune Upgrades",
		tab = "Runes",
		currency = "runeDust",
		zone = "rune_sanctum",
	},
	{
		id = "energy",
		anchor = "EnergyUpgrades",
		name = "Energy Upgrades",
		tab = "Energy",
		currency = "energy",
		zone = "storm_spire",
	},
	{
		id = "transcend",
		anchor = "TranscendUpgrades",
		name = "Transcendence Upgrades",
		tab = "Aether",
		currency = "aether",
		zone = "rift",
	},
} :: { Board }

function Boards.unlocked(board: Board, state: Types.ClientState): boolean
	local data = state.data
	if board.zone and not data.zones[board.zone] then
		return false
	end
	if board.id == "ascension" then
		return data.ascensions > 0
			or data.transcendences > 0
			or BigNum.gt(Theme.balance(data, "shards"), BigNum.zero())
	elseif board.id == "transcend" then
		return data.transcendences > 0 or BigNum.gt(Theme.balance(data, "aether"), BigNum.zero())
	end
	return true
end

function Boards.accent(board: Board): Color3
	return Theme.currencies[board.currency].color
end

return Boards
