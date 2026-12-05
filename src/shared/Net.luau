--!strict
-- Single registry of every RemoteEvent. The server creates them in init (Net.setupServer());
-- clients look them up with Net.event(name). Payload shapes are documented in docs/CONTRACTS.md.
-- Owned by the lead (Claude); ask before adding names.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type EventName =
	-- server -> client
	"StateSnapshot"
	| "EssenceSpawned"
	| "EssenceRemoved"
	| "EssenceCollected"
	| "Notify"
	| "TitleRolled"
	| "RunesOpened"
	| "Ascended"
	| "Transcended"
	| "Rebirthed" -- (Types.RebirthResult) after a successful reset
	| "ZoneUnlocked"
	| "UpgradeBought"
	-- phase 8 server -> client
	| "ResourceSpawned" -- ({ ResourceSpawn })
	| "ResourceRemoved" -- ({ number })
	| "ResourceCollected" -- (ids: { number }, kind: ResourceKind, gained: BigNum)
	| "GalaxyChanged" -- ({ stage, level, xp: BigNum, evolved: boolean, quasar: BigNum? })
	| "MoonNodes" -- ({ { id: number, hp: number, maxHp: number } }) per player node state
	| "CometEvent" -- ({ id: number, phase: "incoming" | "landed" | "claimed" | "faded", position: Vector3, at: number, by: Player? })
	| "ConstellationState" -- ({ figure: string, order: { number }, progress: number, completed: boolean })
	| "ActivityGain" -- ({ currency: CurrencyId, amount: BigNum, position: Vector3? }) floating numbers
	| "TreeNodeBought" -- ({ id: string, levels: number, newLevel: number })
	| "ClassChanged" -- (classId: string, unlockedNew: boolean)
	-- client -> server
	| "CollectEssence"
	| "BuyUpgrade"
	| "Ascend"
	| "Transcend"
	| "Rebirth" -- () request a Rebirth
	| "UnlockZone"
	| "RollTitle"
	| "EquipTitle"
	| "SetSetting"
	| "RequestSnapshot"
	-- phase 8 client -> server
	| "CollectResource" -- (ids: { number }) at most 200
	| "FeedGalaxy" -- () feeds all carried stardust into the Galaxy Core (must stand on the feed ring)
	| "EvolveGalaxy" -- () when the current stage is maxed
	| "MineNode" -- (nodeId: number) one hit; server rate-limits by stats.space.mineInterval
	| "ClaimComet" -- (cometId: number) must be within range of the crash site
	| "StepStar" -- (padIndex: number) constellation pad stepped on
	| "FeedVoid" -- (currency: CurrencyId, fraction: number) fraction in {0.1, 0.5, 1}
	| "BuyTreeNode" -- (nodeId: string, amount: "one" | "max") floor tree tiles
	| "BuyAscensionNode" -- (nodeId: string) Ascension Tree GUI
	| "SelectClass" -- (classId: string)
	-- phase 9 client -> server
	| "Teleport" -- (zoneId: string) teleport-menu travel; any zone (exploration is free), rate-limited
	-- phase 10
	| "ShopPurchase" -- (productKey: string) client asks to buy; server calls MarketplaceService prompt
	| "TokenPurchase" -- (offerKey: string) spend Star Tokens on an in-game boost
	| "PinCurrency" -- (currencyId: string, pinned: boolean)
	| "AchievementsChanged" -- server -> client ({ [id]: level }) after a level-up

local NAMES: { EventName } = {
	"StateSnapshot",
	"EssenceSpawned",
	"EssenceRemoved",
	"EssenceCollected",
	"Notify",
	"TitleRolled",
	"RunesOpened",
	"Ascended",
	"Transcended",
	"Rebirthed",
	"ZoneUnlocked",
	"UpgradeBought",
	"ResourceSpawned",
	"ResourceRemoved",
	"ResourceCollected",
	"GalaxyChanged",
	"MoonNodes",
	"CometEvent",
	"ConstellationState",
	"ActivityGain",
	"TreeNodeBought",
	"ClassChanged",
	"CollectEssence",
	"BuyUpgrade",
	"Ascend",
	"Transcend",
	"Rebirth",
	"UnlockZone",
	"RollTitle",
	"EquipTitle",
	"SetSetting",
	"RequestSnapshot",
	"CollectResource",
	"FeedGalaxy",
	"EvolveGalaxy",
	"MineNode",
	"ClaimComet",
	"StepStar",
	"FeedVoid",
	"BuyTreeNode",
	"BuyAscensionNode",
	"SelectClass",
	"Teleport",
	"ShopPurchase",
	"TokenPurchase",
	"PinCurrency",
	"AchievementsChanged",
}

local FOLDER_NAME = "Net"

local Net = {}

local cache: { [string]: RemoteEvent } = {}

-- Server only. Idempotent; call from any system's init().
function Net.setupServer()
	assert(RunService:IsServer(), "Net.setupServer is server-only")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		cache[name] = remote :: RemoteEvent
	end
end

-- Returns the RemoteEvent; on the client this waits until the server has created it.
function Net.event(name: EventName): RemoteEvent
	local cached = cache[name]
	if cached then
		return cached
	end
	if RunService:IsServer() then
		Net.setupServer()
		return cache[name]
	end
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	local remote = folder:WaitForChild(name) :: RemoteEvent
	cache[name] = remote
	return remote
end

return Net
