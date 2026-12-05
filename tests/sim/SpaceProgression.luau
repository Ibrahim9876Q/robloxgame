--!strict
local Modules = require("../SharedModules")
local Types = require("../../src/shared/Types")

local B, F = Modules.BigNum, Modules.Formulas
local C = Modules.Config
local STAGES = C.Space.GALAXY_STAGES
local ORE_ROUND_TRIP = 14 -- seconds walking between the refinery and the nodes

local STARDUST: Types.CurrencyId = "stardust"
local QUASAR_CORES: Types.CurrencyId = "quasarCores"
local ESSENCE: Types.CurrencyId = "essence"
local VOID_MATTER: Types.CurrencyId = "voidMatter"

type Clock = {
	stars: number,
	moon: number,
	comets: number,
	solar: number,
	constellations: number,
	void: number,
}
type Log = (string, string) -> ()

local SpaceProgression = {}

function SpaceProgression.newClock(): Clock
	return { stars = 0, moon = 0, comets = 0, solar = 0, constellations = 0, void = 0 }
end

local function award(data: Types.PlayerData, currency: Types.CurrencyId, amount: Types.BigNum)
	data.currencies[currency] = B.add(data.currencies[currency], amount)
end

local function complete(clockValue: number, progress: number): (number, number)
	local updated = clockValue + progress
	local count = math.floor(updated)
	return count, updated - count
end

-- Time shares model visits to unlocked islands. A visit includes traversal and setup.
function SpaceProgression.earn(
	data: Types.PlayerData,
	stats: Types.SpaceStats,
	clock: Clock
): number
	local zones = data.zones
	local time = 0

	if zones.starfall_isle then
		local share = 0.25
		time += share
		-- Stars fill while the player is away. A sweep every 60 seconds harvests the stockpile
		-- plus most stars that spawn during visits, capped by the field's capacity.
		local rate = math.min(
			1 / stats.starSpawnInterval,
			stats.starCapacity / 60 + share / stats.starSpawnInterval
		)
		local count
		count, clock.stars = complete(clock.stars, rate * 0.75)
		if count > 0 then
			award(data, STARDUST, B.mulNum(stats.stardustValue, count))
		end
	end
	if zones.lunar_crater then
		local share = 0.06
		time += share
		local tripTime = ORE_ROUND_TRIP + C.Space.MOON_CARRY_CAPACITY * stats.mineInterval
		local trips
		trips, clock.moon = complete(clock.moon, share / tripTime)
		if trips > 0 then
			award(
				data,
				"moonstone",
				B.mulNum(
					stats.moonstonePerHit,
					trips * C.Space.MOON_CARRY_CAPACITY * C.Space.MOON_ORE_GRADE
				)
			)
		end
	end
	if zones.nebula_drift then
		local share = 0.06
		time += share
		local uptime = math.min(0.9, 0.65 * stats.siphonRange / C.Space.BASE_SIPHON_RANGE)
		award(data, "nebulaGas", B.mulNum(stats.nebulaPerSecond, share * uptime))
	end
	if zones.comet_reach then
		local share = 0.05
		time += share
		local count
		count, clock.comets =
			complete(clock.comets, 3 * share / (stats.cometInterval + C.Space.COMET_WARNING))
		if count > 0 then
			award(data, "cometShards", B.mulNum(stats.cometValue, count))
		end
	end
	if zones.solar_array then
		local share = 0.05
		time += share
		local count
		count, clock.solar = complete(clock.solar, share)
		if count > 0 then
			award(data, "solarFlux", B.mulNum(stats.solarPerSecond, count))
		end
	end
	if zones.constellation_peak then
		local share = 0.06
		time += share
		local count
		count, clock.constellations = complete(clock.constellations, share / 20)
		if count > 0 then
			award(data, "starlight", B.mulNum(stats.starlightPerConstellation, count))
		end
	end
	if zones.void_singularity then
		local share = 0.03
		time += share
		local feeds
		feeds, clock.void = complete(clock.void, share / 4)
		if feeds > 0 then
			local balance = data.currencies[ESSENCE]
			local offered = B.mulNum(balance, 0.1)
			local key = F.voidFeedCounter(ESSENCE)
			local reward, updated = F.voidGain(offered, stats.voidMult, data.counters[key])
			if reward.m > 0 then
				data.currencies[ESSENCE] = B.sub(balance, offered)
				data.counters[key] = updated
				award(data, VOID_MATTER, reward)
			end
		end
	end
	return time
end

function SpaceProgression.buy(data: Types.PlayerData, purchases: { [string]: number })
	for _, def in C.Trees do
		local levels, costs = Modules.TreePurchase.plan(data, def, "one")
		if levels > 0 then
			for _, currency in C.Currencies do
				local price = costs[currency.id]
				if price then
					data.currencies[currency.id] = B.sub(data.currencies[currency.id], price)
				end
			end
			data.trees[def.id] = (data.trees[def.id] or 0) + levels
			purchases[def.id] = (purchases[def.id] or 0) + levels
		end
	end
end

function SpaceProgression.feed(data: Types.PlayerData, stats: Types.SpaceStats, log: Log)
	local galaxy = data.galaxy
	local stage = STAGES[galaxy.stage]
	if not data.zones.starfall_isle or galaxy.level >= stage.maxLevel then
		return
	end
	local balance = data.currencies[STARDUST]
	local available = B.add(galaxy.xp, B.mulNum(balance, stats.galaxyFeedMult))
	if B.lt(available, F.galaxyLevelXp(galaxy.stage, galaxy.level)) then
		return
	end
	data.currencies[STARDUST] = B.zero()
	while galaxy.level < stage.maxLevel do
		local xp = F.galaxyLevelXp(galaxy.stage, galaxy.level)
		if B.lt(available, xp) then
			galaxy.xp = available
			return
		end
		available = B.sub(available, xp)
		galaxy.level += 1
	end
	galaxy.xp = B.zero()
	if galaxy.stage < #STAGES then
		award(data, QUASAR_CORES, stats.quasarPerEvolve)
		galaxy.stage += 1
		galaxy.level = 0
		log(`galaxy_{galaxy.stage}`, `Galaxy evolved: {STAGES[galaxy.stage].name}`)
	else
		log("galaxy_max", `{stage.name} maxed (level {galaxy.level})`)
	end
end

return SpaceProgression
