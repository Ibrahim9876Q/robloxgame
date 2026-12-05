--!strict
local BigNum = require(script.Parent.Util.BigNum)
local AscensionTree = require(script.Parent.Config.AscensionTree)
local FloorAccess = require(script.Parent.FloorAccess)
local Formulas = require(script.Parent.Formulas)
local Types = require(script.Parent.Types)

local TreePurchase = {}

function TreePurchase.ascensionNodeUnlocked(
	data: Types.PlayerData,
	def: AscensionTree.Node
): boolean
	local thirdFloor = FloorAccess.entry(3)
	local transcendenceGate = if thirdFloor
			and thirdFloor.requirement.kind == "transcendences"
		then thirdFloor.requirement.amount
		else nil
	local riftAscensions = if transcendenceGate
		then assert(FloorAccess.zone("rift")).requirement.amount
		else 0
	local tracked = data.counters.ascensionsTracked or 0
	local lifetime = (data.counters.ascensionsLifetime or 0)
		+ math.max(0, data.ascensions - tracked)
	local reached =
		math.max(data.ascensions, lifetime, if data.transcendences > 0 then riftAscensions else 0)
	if
		reached < def.requiresAscensions
		or (
			transcendenceGate
			and def.requiresAscensions >= riftAscensions
			and data.transcendences < transcendenceGate
		)
	then
		return false
	end
	for _, parent in def.parents do
		if not data.ascensionTree[parent] then
			return false
		end
	end
	return true
end

-- The legacy calculator remains available to the old tree displays.
local zoneByTree: { [Types.TreeId]: Types.ZoneId } = {
	galaxy = "starfall_isle",
	lunar = "lunar_crater",
	nebula = "nebula_drift",
	comet = "comet_reach",
	solar = "solar_array",
	void = "void_singularity",
	constellation = "constellation_peak",
}

local function unlocked(data: Types.PlayerData, def: Types.TreeNodeDef): boolean
	if not data.zones[zoneByTree[def.tree]] or data.galaxy.stage < (def.galaxyStage or 1) then
		return false
	end
	for _, parent in def.requires do
		if (data.trees[parent] or 0) >= 1 then
			return true
		end
	end
	return #def.requires == 0
end

-- Return the longest affordable prefix of levels and its combined price per currency.
function TreePurchase.plan(
	data: Types.PlayerData,
	def: Types.TreeNodeDef,
	amount: Types.UpgradeBuyAmount
): (number, { [string]: Types.BigNum })
	local total: { [string]: Types.BigNum } = {}
	if not unlocked(data, def) then
		return 0, total
	end
	local level = data.trees[def.id] or 0
	local limit = if amount == "one" then math.min(level + 1, def.maxLevel) else def.maxLevel
	for nextLevel = level, limit - 1 do
		local candidate = table.clone(total)
		for _, price in Formulas.treeNodeCost(def, nextLevel) do
			local currency = price.currency
			local runningTotal = candidate[currency]
			local cost = if runningTotal
				then BigNum.add(runningTotal, price.amount)
				else price.amount
			if BigNum.gt(cost, data.currencies[price.currency]) then
				return nextLevel - level, total
			end
			candidate[currency] = cost
		end
		total = candidate
	end
	return math.max(0, limit - level), total
end

return TreePurchase
