--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

type StateApi = typeof(require(script.Parent.StateService))
type Field = { part: BasePart, definition: Types.FieldDef }
type Drops = {
	field: Field?,
	items: { [number]: Types.EssenceSpawn },
	count: number,
	nextId: number,
	spawnElapsed: number,
	magnetElapsed: number,
	collectTokens: number,
	collectCheckedAt: number,
}
type Candidate = { id: number, distance: number }

local MAX_COLLECT_IDS = 200
local COLLECT_RATE = 12
local COLLECT_BURST = 4
local CHECK_INTERVAL = Config.MIN_SPAWN_INTERVAL / 2
local rng = Random.new()

local EssenceService = {}
local stateService: StateApi
local fields: { Field } = {}
local paleField: Field? = nil
local dropsByPlayer: { [Player]: Drops } = {}

local function addPlayer(player: Player)
	dropsByPlayer[player] = {
		field = nil,
		items = {},
		count = 0,
		nextId = 0,
		spawnElapsed = 0,
		magnetElapsed = 0,
		collectTokens = COLLECT_BURST,
		collectCheckedAt = os.clock(),
	}
end

local function clearDrops(player: Player, drops: Drops)
	if drops.count == 0 then
		return
	end
	local ids: { number } = table.create(drops.count)
	for id in drops.items do
		table.insert(ids, id)
	end
	table.clear(drops.items)
	drops.count = 0
	Net.event("EssenceRemoved"):FireClient(player, ids)
end

local function applyWalkSpeed(player: Player, stats: Types.DerivedStats)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.WalkSpeed ~= stats.walkSpeed then
		humanoid.WalkSpeed = stats.walkSpeed
	end
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function standingField(position: Vector3): Field?
	local closest: Field? = nil
	local closestHeight = math.huge
	for _, field in fields do
		local part = field.part
		local point = part.CFrame:PointToObjectSpace(position)
		local half = part.Size * 0.5
		if math.abs(point.X) <= half.X and math.abs(point.Z) <= half.Z then
			local height = math.abs(point.Y - half.Y)
			if height < closestHeight then
				closest, closestHeight = field, height
			end
		end
	end
	return closest
end

local function spawnDrops(player: Player, drops: Drops, field: Field, stats: Types.DerivedStats)
	local amount = math.floor(math.min(stats.spawnAmount, stats.fieldCapacity - drops.count))
	if amount <= 0 then
		return
	end
	local part = field.part
	local half = part.Size * 0.5
	local insetX = half.X - math.min(2, half.X * 0.25)
	local insetZ = half.Z - math.min(2, half.Z * 0.25)
	local batch: { Types.EssenceSpawn } = table.create(amount)
	for index = 1, amount do
		drops.nextId += 1
		local offset =
			Vector3.new(rng:NextNumber(-insetX, insetX), half.Y, rng:NextNumber(-insetZ, insetZ))
		local item: Types.EssenceSpawn = {
			id = drops.nextId,
			field = field.definition.id,
			position = part.CFrame:PointToWorldSpace(offset),
			tier = stats.essenceTier,
		}
		drops.items[item.id] = item
		batch[index] = item
	end
	drops.count += amount
	Net.event("EssenceSpawned"):FireClient(player, batch)
end

local function award(
	player: Player,
	drops: Drops,
	ids: { number },
	field: Field,
	stats: Types.DerivedStats
)
	if #ids == 0 then
		return
	end
	for _, id in ids do
		drops.items[id] = nil
	end
	drops.count -= #ids
	local gained = BigNum.mulNum(stats.essenceValue, #ids * field.definition.valueMult)
	stateService.addCurrency(player, "essence", gained)
	Net.event("EssenceCollected"):FireClient(player, ids, gained)
end

local function nearer(a: Candidate, b: Candidate): boolean
	return a.distance < b.distance
end

local function collectNearest(
	player: Player,
	drops: Drops,
	field: Field,
	position: Vector3,
	stats: Types.DerivedStats
)
	if drops.count == 0 then
		return
	end
	local candidates: { Candidate } = table.create(drops.count)
	for id, item in drops.items do
		local offset = item.position - position
		table.insert(candidates, { id = id, distance = offset:Dot(offset) })
	end
	table.sort(candidates, nearer)
	local count = math.min(Config.MAGNET_COLLECT_COUNT, #candidates)
	local ids: { number } = table.create(count)
	for index = 1, count do
		ids[index] = candidates[index].id
	end
	award(player, drops, ids, field, stats)
end

local function canRequestCollect(drops: Drops): boolean
	local now = os.clock()
	drops.collectTokens =
		math.min(COLLECT_BURST, drops.collectTokens + (now - drops.collectCheckedAt) * COLLECT_RATE)
	drops.collectCheckedAt = now
	if drops.collectTokens < 1 then
		return false
	end
	drops.collectTokens -= 1
	return true
end

local function collect(player: Player, payload: unknown, ...: unknown)
	local drops = dropsByPlayer[player]
	if
		not drops
		or not canRequestCollect(drops)
		or typeof(payload) ~= "table"
		or select("#", ...) ~= 0
	then
		return
	end
	local requested = payload :: { [unknown]: unknown }
	local length = #requested
	if length == 0 or length > MAX_COLLECT_IDS then
		return
	end
	local seenCount = 0
	for index, id in requested do
		if typeof(index) ~= "number" or index < 1 or index > length or index % 1 ~= 0 then
			return
		end
		if typeof(id) ~= "number" or id < 1 or id > drops.nextId or id % 1 ~= 0 then
			return
		end
		seenCount += 1
	end
	if seenCount ~= length then
		return
	end

	local field = drops.field
	local data = stateService.get(player)
	local stats = stateService.getStats(player)
	local root = getRoot(player)
	if not field or not data or not stats or not root or not data.zones[field.definition.zone] then
		return
	end
	local position = root.Position
	local rangeSquared = (stats.collectRange + Config.COLLECT_RANGE_TOLERANCE) ^ 2
	local ids: { number } = table.create(length)
	local accepted: { [number]: boolean } = {}
	for _, id in requested :: { number } do
		local item = drops.items[id]
		if item and not accepted[id] and item.field == field.definition.id then
			local offset = item.position - position
			if offset:Dot(offset) <= rangeSquared then
				accepted[id] = true
				table.insert(ids, id)
			end
		end
	end
	award(player, drops, ids, field, stats)
end

local function updatePlayer(player: Player, drops: Drops, elapsed: number)
	local data = stateService.get(player)
	local stats = stateService.getStats(player)
	if not data or not stats then
		return
	end
	applyWalkSpeed(player, stats)
	local root = getRoot(player)
	if not root then
		drops.magnetElapsed = 0
		return
	end
	local position = root.Position
	local standing = standingField(position)
	if standing and not data.zones[standing.definition.zone] then
		standing = nil
	end
	local field = standing or paleField
	if drops.field ~= field then
		clearDrops(player, drops)
		drops.field = field
		drops.magnetElapsed = 0
	end
	if not field or not data.zones[field.definition.zone] then
		return
	end

	drops.spawnElapsed += elapsed
	if drops.spawnElapsed >= stats.spawnInterval then
		drops.spawnElapsed %= stats.spawnInterval
		spawnDrops(player, drops, field, stats)
	end

	local interval = stats.magnetInterval
	if interval and standing == field then
		drops.magnetElapsed += elapsed
		if drops.magnetElapsed >= interval then
			drops.magnetElapsed %= interval
			collectNearest(player, drops, field, position, stats)
		end
	else
		drops.magnetElapsed = 0
	end
end

function EssenceService.init()
	Net.setupServer()
end

function EssenceService.start()
	stateService = require(script.Parent.StateService)
	local fieldFolder = Workspace:WaitForChild("World"):WaitForChild("Fields")
	for _, definition in Config.Fields do
		local part = fieldFolder:WaitForChild(definition.id)
		if part:IsA("BasePart") then
			local field = { definition = definition, part = part }
			table.insert(fields, field)
			if definition.id == "pale_field" then
				paleField = field
			end
		end
	end

	local joined = Players.PlayerAdded:Connect(addPlayer)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		dropsByPlayer[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	local speedChanged = stateService.statsChanged:Connect(applyWalkSpeed)
	local reset = stateService.progressReset:Connect(function(player)
		local drops = dropsByPlayer[player]
		if drops then
			clearDrops(player, drops)
			drops.spawnElapsed = 0
			drops.magnetElapsed = 0
		end
	end)
	local remote = Net.event("CollectEssence").OnServerEvent:Connect(collect)
	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= CHECK_INTERVAL then
			for player, drops in dropsByPlayer do
				updatePlayer(player, drops, elapsed)
			end
			elapsed = 0
		end
	end)

	script.Destroying:Once(function()
		joined:Disconnect()
		leaving:Disconnect()
		speedChanged:Disconnect()
		reset:Disconnect()
		remote:Disconnect()
		heartbeat:Disconnect()
		table.clear(dropsByPlayer)
	end)
end

return EssenceService
