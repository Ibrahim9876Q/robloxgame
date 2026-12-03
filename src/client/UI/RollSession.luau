--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

export type Result = { titleId: string, isNew: boolean, auto: boolean }
export type Roll = {
	result: Result?,
	startedAt: number,
	endsAt: number,
	pending: boolean,
}

local Session = {
	changed = Signal.new() :: Signal.Signal<Roll>,
	ticked = Signal.new() :: Signal.Signal<boolean, Types.TitleDef?>,
	revealed = Signal.new() :: Signal.Signal<Result>,
	finished = Signal.new() :: Signal.Signal<Result>,
}

-- Fractions of the reel's duration. Larger gaps near the end sell the slowdown.
local MANUAL_TICKS: { number } = {
	0,
	0.026,
	0.052,
	0.079,
	0.109,
	0.142,
	0.177,
	0.215,
	0.26,
	0.311,
	0.371,
	0.441,
	0.522,
	0.617,
	0.73,
	0.855,
}
local AUTO_TICKS: { number } = { 0, 0.075, 0.159, 0.256, 0.377, 0.527, 0.725 }
local random = Random.new()
local queue: { Result } = {}
local current: Roll = { startedAt = 0, endsAt = 0, pending = false }
local running = false
local playing = false
local awaiting = false
local requestToken = 0
local generation = 0

local function publish()
	current.pending = awaiting or playing
	Session.changed:Fire(table.clone(current))
end

function Session.get(): Roll
	return table.clone(current)
end

function Session.request()
	local state = StateController.get()
	if
		not running
		or not state
		or not state.data.zones.aura_shrine
		or current.pending
		or os.clock() < current.endsAt
	then
		return
	end

	requestToken += 1
	local token = requestToken
	awaiting = true
	publish()
	Net.event("RollTitle"):FireServer()
	task.delay(2, function()
		if running and token == requestToken and awaiting then
			awaiting = false
			publish()
		end
	end)
end

local function waitUntil(deadline: number)
	local remaining = deadline - os.clock()
	if remaining > 0 then
		task.wait(remaining)
	end
end

local function playReel(auto: boolean, token: number, cooldown: number)
	local state = StateController.get()
	local reduced = state ~= nil and state.data.settings.reducedEffects
	-- Leave room for the reveal on servers with a shortened automatic cooldown.
	local duration = if auto then math.min(0.60, cooldown * 0.64) else 2.24
	local started = os.clock()

	if reduced or #Config.Titles <= 1 then
		Session.ticked:Fire(auto, nil)
	else
		local index = random:NextInteger(1, #Config.Titles)
		local ticks = if auto then AUTO_TICKS else MANUAL_TICKS
		for tick = 1, #ticks do
			waitUntil(started + duration * ticks[tick])
			if generation ~= token then
				return
			end
			Session.ticked:Fire(auto, Config.Titles[index])
			index = (index + random:NextInteger(1, #Config.Titles - 1) - 1) % #Config.Titles + 1
		end
	end
	waitUntil(started + duration)
end

local function onRoll(result: Result)
	if not running or not Theme.titles[result.titleId] then
		return
	end
	local state = StateController.get()
	local cooldown = if state then state.stats.titleRollCooldown else Config.BASE_TITLE_COOLDOWN
	requestToken += 1
	awaiting = false
	current.startedAt = os.clock()
	current.endsAt = current.startedAt + cooldown
	table.insert(queue, result)
	if playing then
		publish()
		return
	end

	playing = true
	publish()
	local token = generation
	while generation == token do
		local nextResult = table.remove(queue, 1)
		if not nextResult then
			playing = false
			publish()
			return
		end

		playReel(nextResult.auto, token, cooldown)
		if generation ~= token then
			return
		end
		current.result = nextResult
		publish()
		Session.revealed:Fire(nextResult)
		task.wait(if nextResult.auto then math.min(0.20, cooldown * 0.25) else 0.56)
		if generation ~= token then
			return
		end
		Session.finished:Fire(nextResult)
	end
end

function Session.start(playerGui: PlayerGui)
	if running then
		return
	end
	running = true
	local scope = Scope.new(playerGui)
	scope.onDestroy(function()
		running = false
		generation += 1
		requestToken += 1
		awaiting = false
		playing = false
		table.clear(queue)
		current = { startedAt = 0, endsAt = 0, pending = false }
	end)
	scope.add(Net.event("TitleRolled").OnClientEvent:Connect(onRoll))
end

return Session
