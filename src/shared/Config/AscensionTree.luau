--!strict
local EssenceTiers = require(script.Parent.EssenceTiers)
local FloorAccess = require(script.Parent.Parent.FloorAccess)
local Types = require(script.Parent.Parent.Types)

export type Node = {
	id: string,
	name: string,
	description: string,
	parents: { string },
	column: number,
	row: number,
	requiresAscensions: number,
	cost: { currency: Types.CurrencyId, amount: number },
	effect: { kind: "keepBoard", board: Types.UpgradeBoardId }
		| { kind: "autoFarm", currency: Types.CurrencyId, perSecond: number },
}

local floorOneGate = assert(FloorAccess.entry(2)).requirement.amount
local maxTier = EssenceTiers[#EssenceTiers].ascensionsRequired
local thirdFloor = FloorAccess.entry(3)
local floorTwoGate = if thirdFloor == nil
	then maxTier
	elseif thirdFloor.requirement.kind == "ascensions" then thirdFloor.requirement.amount
	else assert(FloorAccess.zone("rift")).requirement.amount
local fourthFloor = FloorAccess.entry(4)
local floorThreeGate = if fourthFloor then fourthFloor.requirement.amount else maxTier

local nodes: { Node } = {}
local byId: { [string]: Node } = {}

local function add(node: Node)
	nodes[#nodes + 1] = node
	byId[node.id] = node
end

local function keep(
	id: string,
	name: string,
	parent: string,
	column: number,
	board: Types.UpgradeBoardId,
	currency: Types.CurrencyId,
	amount: number
)
	add({
		id = id,
		name = `Keep {name} Upgrades`,
		description = `Keep all {name} upgrades when you Ascend.`,
		parents = { parent },
		column = column,
		row = 1,
		requiresAscensions = floorOneGate,
		cost = { currency = currency, amount = amount },
		effect = { kind = "keepBoard", board = board },
	})
end

local function auto(
	id: string,
	name: string,
	parent: string?,
	column: number,
	row: number,
	requiresAscensions: number,
	currency: Types.CurrencyId,
	amount: number,
	perSecond: number
)
	add({
		id = id,
		name = `Auto {name} ({perSecond}/s)`,
		description = `Earn {perSecond} {name} per second while online.`,
		parents = if parent then { parent } else {},
		column = column,
		row = row,
		requiresAscensions = requiresAscensions,
		cost = { currency = currency, amount = amount },
		effect = { kind = "autoFarm", currency = currency, perSecond = perSecond },
	})
end

-- The root gives a small flat income. Further nodes follow the next floor's gate.
auto("essence_seed", "Essence", nil, 0, 0, 1, "essence", 2e12, 15_000)
keep("keep_rebirth", "Rebirth", "essence_seed", -2, "ascension", "shards", 5_000)
keep("keep_essence", "Essence", "essence_seed", 2, "essence", "essence", 1e14)
auto("auto_essence", "Essence", "essence_seed", 0, 1, floorOneGate, "essence", 8e13, 350_000)
auto("auto_rune_dust", "Rune Dust", "essence_seed", 1, 1, floorOneGate, "runeDust", 30_000, 2)

auto("auto_energy", "Energy", "auto_essence", -2, 2, floorTwoGate, "energy", 2e6, 25)
auto("auto_stardust", "Stardust", "auto_essence", -1, 2, floorTwoGate, "stardust", 1e6, 12)
auto("auto_moonstone", "Moonstone", "auto_essence", 0, 2, floorTwoGate, "moonstone", 65_000, 2)
auto(
	"auto_comet_shards",
	"Comet Shards",
	"auto_essence",
	1,
	2,
	floorTwoGate,
	"cometShards",
	90_000,
	2
)
auto(
	"auto_quasar_cores",
	"Quasar Cores",
	"auto_essence",
	2,
	2,
	floorTwoGate,
	"quasarCores",
	18,
	0.0005
)

auto("auto_aether", "Aether", "auto_energy", -2, 3, floorThreeGate, "aether", 1e6, 5)
auto(
	"auto_nebula_gas",
	"Nebula Gas",
	"auto_stardust",
	-1,
	3,
	floorThreeGate,
	"nebulaGas",
	180_000,
	4
)
auto(
	"auto_solar_flux",
	"Solar Flux",
	"auto_moonstone",
	0,
	3,
	floorThreeGate,
	"solarFlux",
	240_000,
	5
)
auto(
	"auto_void_matter",
	"Void Matter",
	"auto_comet_shards",
	1,
	3,
	floorThreeGate,
	"voidMatter",
	120_000,
	2
)
auto(
	"auto_starlight",
	"Starlight",
	"auto_quasar_cores",
	2,
	3,
	floorThreeGate,
	"starlight",
	85_000,
	2
)

return table.freeze({ nodes = table.freeze(nodes), byId = table.freeze(byId) })
