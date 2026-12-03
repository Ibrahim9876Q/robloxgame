--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local STARLIGHT: Types.CurrencyId = "starlight"

local PAD_COUNT = Config.Space.CONSTELLATION_PAD_COUNT
local ZONE = "constellation_peak"
local MIN_STEPS = 4
local MAX_STEPS = 7
local CHECK_INTERVAL = 0.1
local rng = Random.new()

type Figure = {
	order: { number },
	name: string,
	progress: number,
	lastPad: number?,
	lastRequest: number,
}

local ConstellationService = {}

local function newFigure(previousPad: number?): Figure
	local indices: { number } = table.create(PAD_COUNT)
	for i = 1, PAD_COUNT do
		indices[i] = i
	end
	if previousPad then
		indices[previousPad], indices[PAD_COUNT] = indices[PAD_COUNT], indices[previousPad]
	end
	local count = rng:NextInteger(MIN_STEPS, MAX_STEPS)
	local order: { number } = table.create(count)
	for step = 1, count do
		local limit = if step == 1 and previousPad then PAD_COUNT - 1 else PAD_COUNT
		local randomIndex = rng:NextInteger(step, limit)
		indices[step], indices[randomIndex] = indices[randomIndex], indices[step]
		order[step] = indices[step]
	end
	return {
		order = order,
		name = table.concat(order, "-"),
		progress = 0,
		lastPad = previousPad,
		lastRequest = -math.huge,
	}
end

function ConstellationService.init() end

function ConstellationService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local world = Workspace:WaitForChild("World")
	local constellation = world:WaitForChild("Constellation")
	local region = world:WaitForChild("Zones"):WaitForChild(ZONE)
	assert(region:IsA("BasePart"), "Constellation Peak region must be a BasePart")

	local pads: { BasePart } = table.create(PAD_COUNT)
	for index = 1, PAD_COUNT do
		local pad = constellation:WaitForChild("Pad" .. index)
		assert(pad:IsA("BasePart"), "Constellation pads must be BaseParts")
		pads[index] = pad
	end

	local figures: { [Player]: Figure } = {}
	local changed = Net.event("ConstellationState")
	local function send(player: Player, figure: Figure, completed: boolean)
		changed:FireClient(player, {
			figure = figure.name,
			order = figure.order,
			progress = figure.progress,
			completed = completed,
		})
	end

	local step = Net.event("StepStar").OnServerEvent
		:Connect(function(player, index: unknown, ...: unknown)
			local figure = figures[player]
			local now = os.clock()
			if not figure or now - figure.lastRequest < CHECK_INTERVAL then
				return
			end
			figure.lastRequest = now
			if
				select("#", ...) ~= 0
				or typeof(index) ~= "number"
				or index < 1
				or index > PAD_COUNT
				or index % 1 ~= 0
				or index == figure.lastPad
			then
				return
			end
			local data = state.get(player)
			local stats = state.getStats(player)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if
				not data
				or not data.zones[ZONE]
				or not stats
				or not character
				or not humanoid
				or humanoid.FloorMaterial == Enum.Material.Air
				or not energy.isStandingOnPad(character, pads[index])
			then
				return
			end

			figure.lastPad = index
			if index ~= figure.order[figure.progress + 1] then
				if figure.progress > 0 then
					figure.progress = 0
					send(player, figure, false)
				end
				return
			end
			figure.progress += 1
			if figure.progress < #figure.order then
				send(player, figure, false)
				return
			end

			local gained = stats.space.starlightPerConstellation
			state.mutate(player, function(profile)
				profile.currencies[STARLIGHT] = BigNum.add(profile.currencies[STARLIGHT], gained)
				profile.counters.constellations = (profile.counters.constellations or 0) + 1
			end)
			Net.event("ActivityGain"):FireClient(player, {
				currency = "starlight",
				amount = gained,
				position = pads[index].Position,
			})
			send(player, figure, true)
			local nextFigure = newFigure(index)
			nextFigure.lastRequest = now
			figures[player] = nextFigure
			send(player, nextFigure, false)
		end)

	local leaving = Players.PlayerRemoving:Connect(function(player)
		figures[player] = nil
	end)
	local running = true
	script.Destroying:Once(function()
		running = false
		leaving:Disconnect()
		step:Disconnect()
		table.clear(figures)
	end)

	while running do
		task.wait(CHECK_INTERVAL)
		if not running then
			break
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local figure = figures[player]
			if figure then
				local lastPad = figure.lastPad
				if
					lastPad
					and (not character or not energy.isStandingOnPad(character, pads[lastPad]))
				then
					figure.lastPad = nil
				end
				continue
			end
			local data = state.get(player)
			local root = character and energy.getRoot(character)
			if
				data
				and data.zones[ZONE]
				and root
				and energy.isInsideRegion(root.Position, region)
			then
				local initial = newFigure(nil)
				figures[player] = initial
				send(player, initial, false)
			end
		end
	end
end

return ConstellationService
