--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local StateController = require(script.Parent.Parent.Controllers.StateController)

local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

export type Result = { titleId: string, isNew: boolean, auto: boolean }
export type Roll = {
	candidate: Types.TitleDef?,
	result: Result?,
	startedAt: number,
	endsAt: number,
	pending: boolean,
}

local Session = {
	changed = Signal.new() :: Signal.Signal<Roll>,
	revealed = Signal.new() :: Signal.Signal<Result>,
}

local random = Random.new()
local Config = require(Shared.Config)
local reelSteps = { 0.035, 0.04, 0.05, 0.065, 0.09, 0.13, 0.19 }
local current: Roll = { startedAt = 0, endsAt = 0, pending = false }
local running = false
local requestToken = 0
local reelToken = 0

local function publish()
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
	current.pending = true
	if not state.data.settings.reducedEffects then
		current.candidate = Config.Titles[random:NextInteger(1, #Config.Titles)]
	end
	publish()
	Net.event("RollTitle"):FireServer()
	task.delay(2, function()
		if running and token == requestToken and current.pending then
			current.pending = false
			current.candidate = nil
			publish()
		end
	end)
end

local function onRoll(result: Result)
	local title = Theme.titles[result.titleId]
	local state = StateController.get()
	if not running or not title then
		return
	end
	local cooldown = if state then state.stats.titleRollCooldown else Config.BASE_TITLE_COOLDOWN
	local reduced = state and state.data.settings.reducedEffects
	local tempo = math.min(if result.auto then 0.52 else 1, cooldown / 0.85)
	requestToken += 1
	reelToken += 1
	local token = reelToken
	current.startedAt = os.clock()
	current.endsAt = current.startedAt + cooldown
	current.pending = true
	current.result = nil
	current.candidate = nil

	if not reduced then
		local index = random:NextInteger(1, #Config.Titles)
		for _, delay in reelSteps do
			if not running or token ~= reelToken then
				return
			end
			current.candidate = Config.Titles[index]
			publish()
			index = index % #Config.Titles + 1
			task.wait(delay * tempo)
		end
	end
	if not running or token ~= reelToken then
		return
	end
	current.pending = false
	current.candidate = nil
	current.result = result
	publish()
	Session.revealed:Fire(result)
end

function Session.start(playerGui: PlayerGui)
	if running then
		return
	end
	running = true
	local scope = Scope.new(playerGui)
	scope.onDestroy(function()
		running = false
		requestToken += 1
		reelToken += 1
		current = { startedAt = 0, endsAt = 0, pending = false }
	end)
	scope.add(Net.event("TitleRolled").OnClientEvent:Connect(onRoll))
end

return Session
