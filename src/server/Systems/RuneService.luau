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
local RuneFormulas = require(Shared.RuneFormulas)
local Stats = require(Shared.Stats)
local Types = require(Shared.Types)
local RuneSampling = require(script.Parent.RuneSampling)

type StateApi = typeof(require(script.Parent.StateService))
type Counts = { [string]: number }
type Altar = {
	def: Types.RuneAltarDef,
	part: BasePart,
	range: number,
	runes: { Types.RuneDef },
	unlockAt: { number },
}
type Session = {
	character: Model?,
	altar: Altar?,
	elapsed: number,
	seconds: number,
	counts: Counts,
	pending: { [string]: Counts },
	rareDiscovery: Types.RuneDef?,
}

local CHECK_INTERVAL = 0.2
local REPORT_INTERVAL = 1
local RADIUS_TOLERANCE = 3
local EXACT_ROLL_LIMIT = 32
local RARE_CHANCE = 1000
local DUST: Types.CurrencyId = "runeDust"
local BULK: Types.StatId = "runeBulk"
local rng = Random.new()

local RuneService = {}

local function randomUnit(): number
	return rng:NextNumber()
end

local function rollCounts(altar: Altar, counts: Counts, total: number, luck: number, opened: number)
	if total <= EXACT_ROLL_LIMIT then
		for _ = 1, total do
			local id = Formulas.rollRune(altar.def.id, luck, rng, opened)
			counts[id] = (counts[id] or 0) + 1
		end
		return
	end

	-- Each rarity sees the trials that missed every rarer entry. The common
	-- fallback gets every remaining trial, preserving the total exactly.
	local remaining = total
	for index, rune in altar.runes do
		local amount = 0
		if index == #altar.runes then
			amount = remaining
		elseif Formulas.runeUnlocked(altar.def.id, rune.id, opened) then
			amount = RuneSampling.binomial(remaining, luck / rune.chance, randomUnit)
		end
		if amount > 0 then
			counts[rune.id] = (counts[rune.id] or 0) + amount
			remaining -= amount
			if remaining == 0 then
				break
			end
		end
	end
end

local function record(
	player: Player,
	session: Session,
	altar: Altar,
	state: StateApi,
	cycles: number,
	originalBulk: number,
	copies: number,
	luck: number,
	dustMult: number
)
	local id = altar.def.id
	local seconds = session.seconds
	session.seconds = 0
	state.mutate(player, function(data)
		local progress = data.runeAltars[id]
		if not progress then
			progress = { opened = 0, seconds = 0 }
			data.runeAltars[id] = progress
		end
		progress.seconds += seconds
		if cycles == 0 then
			return
		end

		local counts = session.counts
		local opened = progress.opened
		local remaining = cycles * originalBulk
		local total = remaining * copies
		-- A roll and its copies share a result even when that group crosses a milestone.
		for _, threshold in altar.unlockAt do
			if threshold > opened then
				local beforeUnlock = math.ceil((threshold - opened) / copies)
				if beforeUnlock >= remaining then
					break
				end
				rollCounts(altar, counts, beforeUnlock, luck, opened)
				remaining -= beforeUnlock
				opened += beforeUnlock * copies
			end
		end
		rollCounts(altar, counts, remaining, luck, opened)
		progress.opened += total
		data.runesOpenedTotal += total
		data.counters.runesOpenedNoBulk = (data.counters.runesOpenedNoBulk or 0) + cycles
		data.currencies[DUST] =
			BigNum.add(data.currencies[DUST], BigNum.mulNum(BigNum.new(total), dustMult))

		local pending = session.pending[id]
		if not pending then
			pending = {}
			session.pending[id] = pending
		end
		for _, rune in altar.runes do
			local originals = counts[rune.id]
			if originals then
				local amount = originals * copies
				local owned = data.runes[rune.id] or 0
				local rare = session.rareDiscovery
				if
					owned == 0
					and rune.chance >= RARE_CHANCE
					and (not rare or rune.chance > rare.chance)
				then
					session.rareDiscovery = rune
				end
				data.runes[rune.id] = owned + amount
				pending[rune.id] = (pending[rune.id] or 0) + amount
			end
		end
		table.clear(counts)
	end)
end

local function getAltars(folder: Instance): { Altar }
	local altars: { Altar } = {}
	for _, def in Config.RuneAltars do
		local part = folder:FindFirstChild(def.id)
		local radius = part and part:GetAttribute("Radius")
		if not part or not part:IsA("BasePart") or typeof(radius) ~= "number" or radius <= 0 then
			warn("Missing rune altar Part or Radius at World.RuneAltars." .. def.id)
			continue
		end
		local runes: { Types.RuneDef } = {}
		for _, rune in Config.Runes do
			if rune.altar == def.id then
				table.insert(runes, rune)
			end
		end
		if #runes == 0 then
			warn("Missing rune pool for " .. def.id)
			continue
		end
		table.sort(runes, function(a, b)
			return if a.chance == b.chance then a.order > b.order else a.chance > b.chance
		end)
		local unlockAt: { number } = {}
		for _, milestone in Config.RuneMilestones do
			if milestone.altar == def.id and milestone.kind == "unlockRune" then
				table.insert(unlockAt, milestone.opened)
			end
		end
		table.sort(unlockAt)
		table.insert(altars, {
			def = def,
			part = part,
			range = radius + RADIUS_TOLERANCE,
			runes = runes,
			unlockAt = unlockAt,
		})
	end
	return altars
end

local function altarAt(altars: { Altar }, position: Vector3): Altar?
	local nearest: Altar? = nil
	local best = math.huge
	for _, altar in altars do
		local distance = (position - altar.part.Position).Magnitude
		if distance <= altar.range and distance < best then
			nearest, best = altar, distance
		end
	end
	return nearest
end

function RuneService.init() end

function RuneService.start()
	local state = require(script.Parent.StateService)
	local energy = require(script.Parent.EnergyService)
	local requirements = require(script.Parent.ActivityRequirements)
	local altars = getAltars(Workspace:WaitForChild("World"):WaitForChild("RuneAltars"))
	local opened = Net.event("RunesOpened")
	local notify = Net.event("Notify")
	local sessions: { [Player]: Session } = {}
	local leaving = Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)

	local function updatePlayer(player: Player, duration: number)
		local data = state.get(player)
		local character = player.Character
		local root = character and energy.getRoot(character)
		local altar = if data and root then altarAt(altars, root.Position) else nil
		if data and altar then
			local _, _, met = Formulas.requirementProgress(data, altar.def.requirement)
			if not met then
				requirements.notify(player, altar.def.id)
				altar = nil
			end
		end

		local session = sessions[player]
		if not session then
			if altar then
				sessions[player] = {
					character = character,
					altar = altar,
					elapsed = 0,
					seconds = 0,
					counts = {},
					pending = {},
				}
			end
			return
		end
		local previous = session.altar
		if previous ~= altar or session.character ~= character then
			if previous and session.seconds > 0 then
				record(player, session, previous, state, 0, 0, 1, 0, 0)
			end
			session.character = character
			session.altar = altar
			session.elapsed = 0
			return
		end
		local stats = state.getStats(player)
		if not altar or not data or not stats then
			return
		end
		local cloneBonus = Stats.shopPerks(data)
		local copies = 1 + cloneBonus
		local base = stats.multipliers
		if copies > 1 then
			-- Derived bulk already credits the pass. Remove that factor before local
			-- milestones, then copy each sampled result when crediting rewards.
			base = table.clone(base)
			base[BULK] /= copies
		end
		local opening = RuneFormulas.altarStats(data, altar.def.id, base)
		session.elapsed += duration
		session.seconds += duration
		local cycles = math.floor(session.elapsed / opening.interval)
		if cycles > 0 then
			session.elapsed -= cycles * opening.interval
			record(
				player,
				session,
				altar,
				state,
				cycles,
				opening.bulk,
				copies,
				opening.luck,
				stats.runeDustMult
			)
		elseif session.seconds >= REPORT_INTERVAL then
			record(player, session, altar, state, 0, 0, 1, 0, 0)
		end
	end

	local elapsed, reportElapsed = 0, 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		reportElapsed += dt
		if elapsed >= CHECK_INTERVAL then
			for _, player in Players:GetPlayers() do
				updatePlayer(player, elapsed)
			end
			elapsed = 0
		end
		if reportElapsed < REPORT_INTERVAL then
			return
		end
		reportElapsed = 0
		for player, session in sessions do
			for altar, counts in session.pending do
				if next(counts) then
					opened:FireClient(player, { altar = altar, counts = counts })
					table.clear(counts)
				end
			end
			local rare = session.rareDiscovery
			if rare then
				notify:FireClient(
					player,
					{ text = "Discovered " .. rare.name .. "!", kind = "rare", color = rare.color }
				)
				session.rareDiscovery = nil
			end
			if not session.altar then
				sessions[player] = nil
			end
		end
	end)
	script.Destroying:Once(function()
		leaving:Disconnect()
		heartbeat:Disconnect()
		table.clear(sessions)
	end)
end

return RuneService
