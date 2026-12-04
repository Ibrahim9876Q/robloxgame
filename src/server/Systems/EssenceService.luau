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
type PlotEdge = { outward: Vector3, innerEdge: number }
type Field = {
	part: BasePart,
	definition: Types.FieldDef,
	floors: { [Instance]: boolean },
	edges: { PlotEdge },
}
type Drops = {
	field: Field?,
	items: { [number]: Types.EssenceSpawn },
	count: number,
	nextId: number,
	seeded: boolean,
	spawnElapsed: number,
	magnetElapsed: number,
	collectTokens: number,
	collectCheckedAt: number,
	combo: number,
	comboCharacter: Model?,
	lastPickupAt: number,
	mirroredCombo: number,
	comboMirroredAt: number,
}
type Candidate = { id: number, distance: number }

local MAX_COLLECT_IDS = 200
local COLLECT_RATE = 12
local COLLECT_BURST = 4
local CHECK_INTERVAL = Config.MIN_SPAWN_INTERVAL / 2
local COMBO_MIRROR_INTERVAL = 0.1
local MAX_FIELD_HEIGHT = 15
local STARTER_DROPS = 5
local SPAWN_INSET = 5
local SPAWN_ATTEMPTS = 4
local FLOOR_ALIGNMENT_TOLERANCE = 0.1
local GROUND_CLEARANCE = 0.25
local GROUND_RAY_BELOW = 6
local RAY_START_OFFSET = Vector3.yAxis * MAX_FIELD_HEIGHT
local RAY_DIRECTION = -Vector3.yAxis * (MAX_FIELD_HEIGHT + GROUND_RAY_BELOW)
local rng = Random.new()
local groundQuery = RaycastParams.new()

local EssenceService = {}
local stateService: StateApi
local fields: { Field } = {}
local paleField: Field? = nil
local dropsByPlayer: { [Player]: Drops } = {}

local function mirrorCombo(player: Player, combo: number)
	player:SetAttribute("Combo", combo)
	local ranks = Config.COMBO_RANKS
	for index = #ranks, 1, -1 do
		local rank = ranks[index]
		if combo >= rank.combo then
			player:SetAttribute("ComboRank", rank.rank)
			break
		end
	end
end

local function refreshCombo(drops: Drops, character: Model?, now: number)
	if drops.comboCharacter ~= character or now - drops.lastPickupAt > Config.COMBO_TIMEOUT then
		drops.comboCharacter = character
		drops.combo = 0
	end
end

local function addPlayer(player: Player)
	local now = os.clock()
	dropsByPlayer[player] = {
		field = nil,
		items = {},
		count = 0,
		nextId = 0,
		seeded = false,
		spawnElapsed = 0,
		magnetElapsed = 0,
		collectTokens = COLLECT_BURST,
		collectCheckedAt = now,
		combo = 0,
		comboCharacter = player.Character,
		lastPickupAt = -math.huge,
		mirroredCombo = 0,
		comboMirroredAt = now,
	}
	mirrorCombo(player, 0)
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
		local height = point.Y - half.Y
		if
			height >= 0
			and height <= MAX_FIELD_HEIGHT
			and height < closestHeight
			and math.abs(point.X) <= half.X
			and math.abs(point.Z) <= half.Z
		then
			closest, closestHeight = field, height
		end
	end
	return closest
end

local function fieldGeometry(part: BasePart, definition: Types.FieldDef, geometry: Instance): Field
	local field: Field =
		{ part = part, definition = definition, floors = { [part] = true }, edges = {} }
	local center = part.CFrame:PointToWorldSpace(Vector3.yAxis * (part.Size.Y / 2))
	-- Plots sit inside per-floor folders (Geometry/Floor1/<plot>), so search descendants.
	for _, floor in geometry:GetDescendants() do
		if floor.Name ~= "Field Foundation" or not floor:IsA("BasePart") then
			continue
		end
		local plot = floor.Parent :: Instance
		local top = floor.CFrame:PointToWorldSpace(Vector3.yAxis * (floor.Size.Y / 2))
		if (center - top).Magnitude > FLOOR_ALIGNMENT_TOLERANCE then
			continue
		end

		field.floors[floor] = true
		for _, detail in plot:GetChildren() do
			if not detail:IsA("BasePart") then
				continue
			end
			if detail.Name == "Honed Plot Tile" then
				field.floors[detail] = true
			elseif detail.Name == "Basalt Curb" then
				-- The foundation spans the full rectangle and the decorative curb is non-queryable.
				local outward = detail.CFrame.RightVector
				if outward:Dot(detail.Position - center) < 0 then
					outward = -outward
				end
				local innerEdge = outward:Dot(detail.Position) - detail.Size.X / 2
				table.insert(field.edges, { outward = outward, innerEdge = innerEdge })
			end
		end
		break
	end
	return field
end

local function insidePlot(field: Field, position: Vector3): boolean
	for _, edge in field.edges do
		if edge.outward:Dot(position) >= edge.innerEdge then
			return false
		end
	end
	return true
end

local function spawnDrops(
	player: Player,
	drops: Drops,
	field: Field,
	stats: Types.DerivedStats,
	requested: number
)
	local amount = math.floor(math.min(requested, stats.fieldCapacity - drops.count))
	if amount <= 0 then
		return
	end
	local part = field.part
	local frame = part.CFrame
	local half = part.Size * 0.5
	local insetX = half.X - SPAWN_INSET
	local insetZ = half.Z - SPAWN_INSET
	if insetX < 0 or insetZ < 0 then
		return
	end
	local batch: { Types.EssenceSpawn } = table.create(amount)
	for _ = 1, amount * SPAWN_ATTEMPTS do
		local offset = Vector3.new(
			if insetX > 0 then rng:NextNumber(-insetX, insetX) else 0,
			half.Y,
			if insetZ > 0 then rng:NextNumber(-insetZ, insetZ) else 0
		)
		local surface = frame:PointToWorldSpace(offset)
		if not insidePlot(field, surface) then
			continue
		end
		local hit = Workspace:Raycast(surface + RAY_START_OFFSET, RAY_DIRECTION, groundQuery)
		if not hit or not field.floors[hit.Instance] then
			continue
		end
		drops.nextId += 1
		local item: Types.EssenceSpawn = {
			id = drops.nextId,
			field = field.definition.id,
			position = hit.Position + Vector3.yAxis * GROUND_CLEARANCE,
			tier = stats.essenceTier,
		}
		drops.items[item.id] = item
		table.insert(batch, item)
		if #batch == amount then
			break
		end
	end
	if #batch > 0 then
		drops.count += #batch
		Net.event("EssenceSpawned"):FireClient(player, batch)
	end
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
	local now = os.clock()
	refreshCombo(drops, player.Character, now)
	drops.lastPickupAt = now
	local units = 0
	-- Apply each drop's own tier of the combo bonus so batching cannot change the payout.
	for _, id in ids do
		drops.items[id] = nil
		drops.combo += 1
		units += math.min(
			Config.COMBO_MAX_MULT,
			1 + Config.COMBO_MULT_PER_LOG * math.log10(1 + drops.combo)
		)
	end
	drops.count -= #ids
	local gained = BigNum.mulNum(stats.essenceValue, units * field.definition.valueMult)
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

	if not drops.seeded then
		drops.seeded = true
		spawnDrops(player, drops, field, stats, math.max(STARTER_DROPS, stats.spawnAmount))
	else
		drops.spawnElapsed += elapsed
		if drops.spawnElapsed >= stats.spawnInterval then
			drops.spawnElapsed %= stats.spawnInterval
			spawnDrops(player, drops, field, stats, stats.spawnAmount)
		end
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
	local world = Workspace:WaitForChild("World")
	local geometry = world:WaitForChild("Geometry")
	local fieldFolder = world:WaitForChild("Fields")
	-- World geometry and terrain can block a sample without serving as that field's floor.
	groundQuery.FilterType = Enum.RaycastFilterType.Include
	groundQuery.FilterDescendantsInstances = { geometry, fieldFolder, Workspace.Terrain }
	groundQuery.IgnoreWater = true
	for _, definition in Config.Fields do
		local part = fieldFolder:WaitForChild(definition.id)
		if part:IsA("BasePart") then
			local field = fieldGeometry(part, definition, geometry)
			table.insert(fields, field)
			if definition.id == "pale_field" then
				paleField = field
			end
		end
	end

	local joined = Players.PlayerAdded:Connect(addPlayer)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		dropsByPlayer[player] = nil
		mirrorCombo(player, 0)
	end)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	local speedChanged = stateService.statsChanged:Connect(applyWalkSpeed)
	local reset = stateService.progressReset:Connect(function(player)
		local drops = dropsByPlayer[player]
		if drops then
			drops.combo = 0
			drops.lastPickupAt = -math.huge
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
			local now = os.clock()
			for player, drops in dropsByPlayer do
				refreshCombo(drops, player.Character, now)
				updatePlayer(player, drops, elapsed)
				if
					drops.combo ~= drops.mirroredCombo
					and now - drops.comboMirroredAt >= COMBO_MIRROR_INTERVAL
				then
					drops.mirroredCombo = drops.combo
					drops.comboMirroredAt = now
					mirrorCombo(player, drops.combo)
				end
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
