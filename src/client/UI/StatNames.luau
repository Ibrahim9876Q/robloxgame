--!strict
local names: { [string]: string } = {
	essenceMult = "Essence",
	spawnSpeed = "Spawn Speed",
	spawnAmount = "Spawn Amount",
	fieldCapacity = "Field Capacity",
	collectRange = "Collect Range",
	walkSpeed = "Walk Speed",
	shardMult = "Shard Yield",
	magnetLevel = "Magnet Level",
	keepSpawnUpgrades = "Keep Spawn Upgrades",
	runeSpeed = "Rune Speed",
	runeBulk = "Rune Bulk",
	runeLuck = "Rune Luck",
	runeDustMult = "Rune Dust",
	energyMult = "Energy",
	titleLuck = "Title Luck",
	aetherMult = "Aether",
	keepEssenceUpgrades = "Keep Essence Upgrades",
	autoAscend = "Auto Ascend",
}

return table.freeze(names)
