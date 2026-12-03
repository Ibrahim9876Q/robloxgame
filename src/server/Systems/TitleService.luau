--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

type StateApi = typeof(require(script.Parent.StateService))
type RollSession = {
	lastRolled: number,
	lastRequest: number,
	lastEquipRequest: number,
}

local RARE_BROADCAST_CHANCE = 10000
local REQUEST_INTERVAL = 0.15
local AUTO_CHECK_INTERVAL = Config.MIN_TITLE_COOLDOWN / 5
local rng = Random.new()

local TitleService = {}
local definitions: { [string]: Types.TitleDef } = {}
local longestId = 0
for _, definition in Config.Titles do
	definitions[definition.id] = definition
	longestId = math.max(longestId, #definition.id)
end

local function roll(
	player: Player,
	state: StateApi,
	data: Types.PlayerData,
	session: RollSession,
	now: number,
	auto: boolean
)
	local stats = state.getStats(player)
	if not stats or now - session.lastRolled < stats.titleRollCooldown then
		return
	end
	local titleId = Formulas.rollTitle(stats.titleLuck, rng)
	local definition = definitions[titleId]
	if not definition then
		return
	end
	session.lastRolled = now
	local owned = data.titles[titleId] or 0
	local current = data.equippedTitle
	local equipped = if current then definitions[current] else nil
	state.mutate(player, function(profile)
		profile.titles[titleId] = owned + 1
		profile.titleRolls += 1
		profile.bestTitleRank = math.max(profile.bestTitleRank, Formulas.titleRank(titleId))
		if not equipped or definition.chance > equipped.chance then
			profile.equippedTitle = titleId
		end
	end)
	Net.event("TitleRolled")
		:FireClient(player, { titleId = titleId, isNew = owned == 0, auto = auto })
	if definition.chance >= RARE_BROADCAST_CHANCE then
		Net.event("Notify"):FireAllClients({
			text = `{player.DisplayName} rolled {definition.name} (1 in {BigNum.format(
				definition.chance
			)})!`,
			kind = "rare",
			color = definition.primary,
		})
	end
end

function TitleService.init()
	Net.setupServer()
end

function TitleService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local pad = Workspace:WaitForChild("World"):WaitForChild("Pads"):WaitForChild("TitleRoll")
	assert(pad:IsA("BasePart"), "World.Pads.TitleRoll must be a BasePart")
	local function tryRoll(player: Player, session: RollSession, now: number, auto: boolean)
		local data = state.get(player)
		if not data then
			return
		end
		if auto and data.settings.autoRoll and data.zones.aura_shrine then
			roll(player, state, data, session, now, true)
			return
		end
		local character = player.Character
		if not character or not energy.isStandingOnPad(character, pad) then
			return
		end
		if not data.zones.aura_shrine then
			requirements.notify(player, "aura_shrine")
			return
		end
		roll(player, state, data, session, now, auto)
	end
	local sessions: { [Player]: RollSession } = {}
	local function addPlayer(player: Player)
		sessions[player] =
			{ lastRolled = -math.huge, lastRequest = -math.huge, lastEquipRequest = -math.huge }
	end
	local joined = Players.PlayerAdded:Connect(addPlayer)
	local leaving = Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
	local manual = Net.event("RollTitle").OnServerEvent
		:Connect(function(player: Player, ...: unknown)
			local now = os.clock()
			local session = sessions[player]
			if not session or now - session.lastRequest < REQUEST_INTERVAL then
				return
			end
			session.lastRequest = now
			if select("#", ...) == 0 then
				tryRoll(player, session, now, false)
			end
		end)
	local equip = Net.event("EquipTitle").OnServerEvent
		:Connect(function(player: Player, id: unknown, ...: unknown)
			local now = os.clock()
			local session = sessions[player]
			if not session or now - session.lastEquipRequest < REQUEST_INTERVAL then
				return
			end
			session.lastEquipRequest = now
			if select("#", ...) ~= 0 then
				return
			end
			local titleId: string? = nil
			if id ~= nil then
				if typeof(id) ~= "string" or #id > longestId or not definitions[id] then
					return
				end
				titleId = id
			end
			local data = state.get(player)
			if not data or not data.zones.aura_shrine or data.equippedTitle == titleId then
				return
			end
			if titleId and (data.titles[titleId] or 0) <= 0 then
				return
			end
			state.mutate(player, function(profile)
				profile.equippedTitle = titleId
			end)
		end)
	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= AUTO_CHECK_INTERVAL then
			elapsed %= AUTO_CHECK_INTERVAL
			local now = os.clock()
			for player, session in sessions do
				tryRoll(player, session, now, true)
			end
		end
	end)
	script.Destroying:Once(function()
		joined:Disconnect()
		leaving:Disconnect()
		manual:Disconnect()
		equip:Disconnect()
		heartbeat:Disconnect()
		table.clear(sessions)
	end)
end

return TitleService
