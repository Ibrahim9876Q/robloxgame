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
	| "ZoneUnlocked"
	| "UpgradeBought"
	-- client -> server
	| "CollectEssence"
	| "BuyUpgrade"
	| "Ascend"
	| "Transcend"
	| "UnlockZone"
	| "RollTitle"
	| "EquipTitle"
	| "SetSetting"
	| "RequestSnapshot"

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
	"ZoneUnlocked",
	"UpgradeBought",
	"CollectEssence",
	"BuyUpgrade",
	"Ascend",
	"Transcend",
	"UnlockZone",
	"RollTitle",
	"EquipTitle",
	"SetSetting",
	"RequestSnapshot",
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
