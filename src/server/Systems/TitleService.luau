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
local TitleRanks = require(Shared.TitleRanks)
local Types = require(Shared.Types)

type StateApi = typeof(require(script.Parent.StateService))
type RollSession = {
	lastRolled: number,
	lastRequest: number,
	lastEquipRequest: number,
	connections: { RBXScriptConnection },
	rigConnection: RBXScriptConnection?,
	vipHumanoid: Humanoid?,
	originalDisplayName: string?,
}

local REQUEST_INTERVAL = 0.15
local AUTO_CHECK_INTERVAL = Config.MIN_TITLE_COOLDOWN / 5
local SECONDARY_PREFIX = "equippedTitle2_"
local rng = Random.new()

local TitleService = {}
local longestId = 0
for _, definition in Config.Titles do
	longestId = math.max(longestId, #definition.id)
end

local function hasSecondarySlot(player: Player): boolean
	local count = player:GetAttribute("TitleSlotCount")
	return typeof(count) == "number" and count >= 2
end

local function savedSecondary(data: Types.PlayerData): string?
	for _, title in Config.Titles do
		local id = title.id
		if data.counters[SECONDARY_PREFIX .. id] == 1 and (data.titles[id] or 0) > 0 then
			return id
		end
	end
	return nil
end

local function saveSecondary(data: Types.PlayerData, previous: string?, titleId: string?)
	-- Key by stable title ID in the existing saved counters map.
	if previous then
		data.counters[SECONDARY_PREFIX .. previous] = nil
	end
	if titleId then
		data.counters[SECONDARY_PREFIX .. titleId] = 1
	end
end

local function syncSecondary(player: Player, data: Types.PlayerData?)
	local secondary = if data and hasSecondarySlot(player) then savedSecondary(data) else nil
	if data and secondary == data.equippedTitle then
		secondary = nil
	end
	if player:GetAttribute("TitleSecondary") ~= secondary then
		player:SetAttribute("TitleSecondary", secondary)
	end
end

local function restoreVipName(session: RollSession)
	local humanoid = session.vipHumanoid
	local original = session.originalDisplayName
	if humanoid and original ~= nil then
		humanoid.DisplayName = original
	end
	session.vipHumanoid, session.originalDisplayName = nil, nil
end

local function syncVipName(player: Player, session: RollSession)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local title = player:GetAttribute("VIPTitle")
	if
		session.vipHumanoid
		and (session.vipHumanoid ~= humanoid or typeof(title) ~= "string" or title == "")
	then
		restoreVipName(session)
	end
	if humanoid and typeof(title) == "string" and title ~= "" then
		if session.vipHumanoid ~= humanoid then
			session.vipHumanoid = humanoid
			session.originalDisplayName = humanoid.DisplayName
		end
		humanoid.DisplayName = title .. " · " .. player.DisplayName
	end
end

local function awardRoll(
	player: Player,
	state: StateApi,
	data: Types.PlayerData,
	definition: Types.TitleDef,
	auto: boolean
): boolean
	local titleId = definition.id
	local owned = data.titles[titleId] or 0
	local current = data.equippedTitle
	local equipped = if current then TitleRanks.find(current) else nil
	local promote = not equipped or definition.chance > equipped.chance
	local awarded = false
	state.mutate(player, function(profile)
		awarded = true
		profile.titles[titleId] = owned + 1
		profile.titleRolls += 1
		profile.bestTitleRank = math.max(profile.bestTitleRank, Formulas.titleRank(titleId))
		if hasSecondarySlot(player) and (promote or owned == 0) then
			local secondary = savedSecondary(profile)
			if not secondary or (promote and secondary == titleId) then
				local other = if promote then current else titleId
				if
					other
					and other ~= (if promote then titleId else current)
					and TitleRanks.find(other)
					and (profile.titles[other] or 0) > 0
				then
					saveSecondary(profile, secondary, other)
				end
			end
		end
		if promote then
			profile.equippedTitle = titleId
		end
	end)
	if not awarded then
		return false
	end
	if promote or owned == 0 then
		syncSecondary(player, data)
	end
	Net.event("TitleRolled")
		:FireClient(player, { titleId = titleId, isNew = owned == 0, auto = auto })
	if definition.chance >= Config.RARE_TITLE_TOAST_ODDS then
		local playerName = player.DisplayName
		Net.event("Notify"):FireAllClients({
			text = `{playerName} rolled {definition.name} (1 in {BigNum.format(definition.chance)})!`,
			kind = "rare",
			color = definition.primary,
			titleAnnouncement = if definition.chance >= Config.TITLE_ANNOUNCEMENT_ODDS
				then {
					userId = player.UserId,
					playerName = playerName,
					titleId = titleId,
					titleName = definition.name,
					odds = definition.chance,
					isNew = owned == 0,
				}
				else nil,
		})
	end
	return true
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
	session.lastRolled = now
	awardRoll(player, state, data, assert(TitleRanks.find(titleId)), auto)
end

function TitleService.studioRoll(player: Player, titleId: string, auto: boolean): boolean
	if not RunService:IsStudio() then
		return false
	end
	local state = require(script.Parent.StateService)
	local data = state.get(player)
	local definition = TitleRanks.find(titleId)
	return data ~= nil and definition ~= nil and awardRoll(player, state, data, definition, auto)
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
		if sessions[player] then
			return
		end
		local session: RollSession = {
			lastRolled = -math.huge,
			lastRequest = -math.huge,
			lastEquipRequest = -math.huge,
			connections = {},
		}
		sessions[player] = session
		local function refreshSecondary()
			syncSecondary(player, state.get(player))
		end
		local function refreshVip()
			syncVipName(player, session)
		end
		local function attachCharacter(character: Model?)
			if session.rigConnection then
				session.rigConnection:Disconnect()
				session.rigConnection = nil
			end
			if character then
				session.rigConnection = character.ChildAdded:Connect(function(child)
					if child:IsA("Humanoid") then
						refreshVip()
					end
				end)
			end
			refreshVip()
		end
		table.insert(
			session.connections,
			player:GetAttributeChangedSignal("TitleSlotCount"):Connect(refreshSecondary)
		)
		table.insert(
			session.connections,
			player:GetAttributeChangedSignal("Title"):Connect(refreshSecondary)
		)
		table.insert(
			session.connections,
			player:GetAttributeChangedSignal("VIPTitle"):Connect(refreshVip)
		)
		table.insert(session.connections, player.CharacterAdded:Connect(attachCharacter))
		refreshSecondary()
		attachCharacter(player.Character)
	end
	local function removePlayer(player: Player)
		local session = sessions[player]
		if not session then
			return
		end
		sessions[player] = nil
		for _, connection in session.connections do
			connection:Disconnect()
		end
		if session.rigConnection then
			session.rigConnection:Disconnect()
		end
		restoreVipName(session)
	end
	local joined = Players.PlayerAdded:Connect(addPlayer)
	local leaving = Players.PlayerRemoving:Connect(removePlayer)
	local loaded = state.loaded:Connect(function(player)
		syncSecondary(player, state.get(player))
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
			if select("#", ...) > 1 then
				return
			end
			local requestedSlot: unknown = ...
			if requestedSlot ~= nil and requestedSlot ~= 1 and requestedSlot ~= 2 then
				return
			end
			local secondarySlot = requestedSlot == 2
			if secondarySlot and not hasSecondarySlot(player) then
				return
			end
			local titleId: string? = nil
			if id ~= nil then
				if typeof(id) ~= "string" or #id > longestId or not TitleRanks.find(id) then
					return
				end
				titleId = id
			end
			local data = state.get(player)
			if not data or not data.zones.aura_shrine then
				return
			end
			if titleId and (data.titles[titleId] or 0) <= 0 then
				return
			end
			local primary = data.equippedTitle
			local secondary = savedSecondary(data)
			if (if secondarySlot then secondary else primary) == titleId then
				return
			end
			state.mutate(player, function(profile)
				if secondarySlot then
					if titleId and titleId == primary then
						profile.equippedTitle = secondary
					end
					saveSecondary(profile, secondary, titleId)
				else
					if titleId and titleId == secondary then
						saveSecondary(
							profile,
							secondary,
							if hasSecondarySlot(player) then primary else nil
						)
					end
					profile.equippedTitle = titleId
				end
			end)
			syncSecondary(player, data)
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
		loaded:Disconnect()
		manual:Disconnect()
		equip:Disconnect()
		heartbeat:Disconnect()
		for player in sessions do
			removePlayer(player)
		end
	end)
end

return TitleService
