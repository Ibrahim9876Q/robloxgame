--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local BigNum = require(Shared.Util.BigNum)
local Types = require(Shared.Types)

local RuneCatalog = {}
local pools: { [Types.RuneAltarId]: { Types.RuneDef } } = {}
local milestones: { [Types.RuneAltarId]: { Types.RuneMilestoneDef } } = {}
local byId: { [string]: Types.RuneDef } = {}
for _, altar in Config.RuneAltars do
	pools[altar.id], milestones[altar.id] = {}, {}
end
for _, def in Config.Runes do
	table.insert(pools[def.altar], def)
	byId[def.id] = def
end
for _, def in Config.RuneMilestones do
	table.insert(milestones[def.altar], def)
end
for _, pool in pools do
	table.sort(pool, function(a, b)
		return if a.chance == b.chance then a.order < b.order else a.chance < b.chance
	end)
end
for _, list in milestones do
	table.sort(list, function(a, b)
		return a.opened < b.opened
	end)
end
RuneCatalog.pools = pools
RuneCatalog.milestones = milestones
RuneCatalog.byId = byId

local tiers = {
	{ name = "Common", color = Color3.fromRGB(193, 224, 247) },
	{ name = "Uncommon", color = Color3.fromRGB(132, 251, 169) },
	{ name = "Rare", color = Color3.fromRGB(108, 195, 255) },
	{ name = "Epic", color = Color3.fromRGB(196, 143, 255) },
	{ name = "Mythic", color = Color3.fromRGB(255, 153, 220) },
	{ name = "Legendary", color = Color3.fromRGB(255, 184, 107) },
	{ name = "Astral", color = Color3.fromRGB(255, 232, 122) },
	{ name = "Cosmic", color = Color3.fromRGB(142, 255, 241) },
}
RuneCatalog.tiers = tiers

function RuneCatalog.tier(def: Types.RuneDef): number
	return math.clamp(def.order, 1, #tiers)
end

function RuneCatalog.displayName(def: Types.RuneDef, owned: number): string
	return if owned > 0 then string.upper(def.name) else "???"
end

function RuneCatalog.odds(denominator: number): string
	return "1/"
		.. (
			if denominator >= 1000 and denominator < 1e6
				then BigNum.format(denominator / 1000) .. "K"
				else BigNum.format(denominator)
		)
end

function RuneCatalog.chance(probability: number): string
	if probability == 0 or probability >= 0.01 then
		return BigNum.format(probability * 100) .. "%"
	end
	return RuneCatalog.odds(1 / probability)
end

function RuneCatalog.probabilities(
	altar: Types.RuneAltarId,
	luck: number,
	opened: number
): { number }
	local pool = pools[altar]
	local chances: { number } = table.create(#pool)
	local remaining = 1
	for index = #pool, 1, -1 do
		local def = pool[index]
		if index == 1 then
			chances[index] = remaining
		elseif Formulas.runeUnlocked(altar, def.id, opened) then
			local roll = math.min(1, luck / def.chance)
			chances[index] = remaining * roll
			remaining *= 1 - roll
		else
			-- Keep the base rate visible for milestone runes.
			chances[index] = 1 / def.chance
		end
	end
	return chances
end

return RuneCatalog
