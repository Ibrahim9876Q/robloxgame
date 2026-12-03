--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local NEBULA_GAS: Types.CurrencyId = "nebulaGas"

local Space = Config.Space
local ZONE = "nebula_drift"
local TICK = 0.25
local DRAIN_TICKS = 16
local DRIFT_SPEED = 3
local DRIFT_RATE = 0.4
local WISP_HEIGHT = 2
local rng = Random.new()

type Wisp = { spawn: Types.ResourceSpawn, velocity: Vector3, ticksLeft: number }
type Drift = { wisps: { Wisp }, nextId: number }
type Cell = { center: Vector2, size: Vector2 }

local NebulaService = {}

local function makeCells(size: Vector3): { Cell }
	local count = Space.NEBULA_WISP_COUNT
	local rows = math.clamp(math.round(math.sqrt(count * size.Z / size.X)), 1, count)
	local cells: { Cell } = table.create(count)
	local depth = size.Z / rows
	for row = 1, rows do
		local columns = math.floor(row * count / rows) - math.floor((row - 1) * count / rows)
		local width = size.X / columns
		for column = 1, columns do
			table.insert(cells, {
				center = Vector2.new(
					(column - 0.5) * width - size.X / 2,
					(row - 0.5) * depth - size.Z / 2
				),
				size = Vector2.new(width, depth),
			})
		end
	end
	return cells
end

local function spawnWisp(drift: Drift, field: BasePart, cell: Cell): Wisp
	local half = cell.size * 0.5
	local speed = math.min(DRIFT_SPEED, math.min(half.X, half.Y) * DRIFT_RATE / 2)
	local inset = speed / DRIFT_RATE
	local angle = rng:NextNumber(0, math.pi * 2)
	local velocity =
		field.CFrame:VectorToWorldSpace(Vector3.new(math.cos(angle), 0, math.sin(angle)) * speed)
	drift.nextId += 2
	local spawn: Types.ResourceSpawn = {
		id = drift.nextId,
		kind = "nebula",
		position = field.CFrame:PointToWorldSpace(
			Vector3.new(
				cell.center.X + rng:NextNumber(-half.X + inset, half.X - inset),
				field.Size.Y * 0.5 + WISP_HEIGHT,
				cell.center.Y + rng:NextNumber(-half.Y + inset, half.Y - inset)
			)
		),
		velocity = velocity,
	}
	return { spawn = spawn, velocity = velocity, ticksLeft = DRAIN_TICKS }
end

function NebulaService.init() end

function NebulaService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local world = Workspace:WaitForChild("World")
	local field = world:WaitForChild("Fields"):WaitForChild("nebula_field")
	local region = world:WaitForChild("Zones"):WaitForChild(ZONE)
	assert(
		field:IsA("BasePart") and region:IsA("BasePart"),
		"Nebula Field and region must be BaseParts"
	)

	local cells = makeCells(field.Size)
	local drifts: { [Player]: Drift } = {}
	local leaving = Players.PlayerRemoving:Connect(function(player)
		drifts[player] = nil
	end)
	local running = true
	script.Destroying:Once(function()
		running = false
		leaving:Disconnect()
		table.clear(drifts)
	end)

	while running do
		task.wait(TICK)
		if not running then
			break
		end
		-- The spawn position is the drift midpoint. Both peers use this same clock
		-- and phase, so wisps stay on the field without position replication.
		local travel = math.sin(Workspace:GetServerTimeNow() * DRIFT_RATE) / DRIFT_RATE
		for _, player in Players:GetPlayers() do
			local data = state.get(player)
			local stats = state.getStats(player)
			if not data or not stats then
				continue
			end
			local character = player.Character
			local root = character and energy.getRoot(character)
			if not root or not energy.isInsideRegion(root.Position, region) then
				continue
			end
			if not data.zones[ZONE] then
				requirements.notify(player, ZONE)
				continue
			end
			local existing = drifts[player]
			local drift: Drift = existing or { wisps = {}, nextId = 0 }
			if not existing then
				drifts[player] = drift
				local batch: { Types.ResourceSpawn } = table.create(#cells)
				for index, cell in cells do
					local wisp = spawnWisp(drift, field, cell)
					drift.wisps[index] = wisp
					batch[index] = wisp.spawn
				end
				Net.event("ResourceSpawned"):FireClient(player, batch)
			end

			local closestIndex = 0
			local closestDistance = stats.space.siphonRange
			local position = Vector3.zero
			for index, wisp in drift.wisps do
				local wispPosition = wisp.spawn.position + wisp.velocity * travel
				local distance = (root.Position - wispPosition).Magnitude
				if distance <= closestDistance then
					closestIndex, closestDistance, position = index, distance, wispPosition
				end
			end
			if closestIndex == 0 then
				continue
			end
			local wisp = drift.wisps[closestIndex]
			wisp.ticksLeft -= 1
			local gained = BigNum.mulNum(stats.space.nebulaPerSecond, TICK)
			local drained = wisp.ticksLeft == 0
			state.mutate(player, function(profile)
				profile.currencies[NEBULA_GAS] = BigNum.add(profile.currencies[NEBULA_GAS], gained)
				if drained then
					profile.counters.wispsDrained = (profile.counters.wispsDrained or 0) + 1
				end
			end)
			Net.event("ActivityGain"):FireClient(player, {
				currency = "nebulaGas",
				amount = gained,
				position = position,
			})
			if drained then
				local replacement = spawnWisp(drift, field, cells[closestIndex])
				drift.wisps[closestIndex] = replacement
				Net.event("ResourceRemoved"):FireClient(player, { wisp.spawn.id })
				Net.event("ResourceSpawned"):FireClient(player, { replacement.spawn })
			end
		end
	end
end

return NebulaService
