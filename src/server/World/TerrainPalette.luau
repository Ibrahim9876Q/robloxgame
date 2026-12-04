--!strict

local Layout = require(script.Parent.Layout)
local M = Enum.Material
local rgb = Color3.fromRGB

local Palette = {}
local colors = {
	[M.Asphalt] = rgb(77, 60, 112),
	[M.Rock] = rgb(74, 57, 112),
	[M.Slate] = rgb(95, 78, 153),
	[M.Basalt] = rgb(110, 65, 158),
	[M.Concrete] = rgb(134, 97, 169),
	[M.Ice] = rgb(69, 115, 174),
	[M.Glacier] = rgb(94, 146, 215),
	[M.Salt] = rgb(167, 127, 199),
}

type Biome = { core: Enum.Material, patches: Enum.Material, border: Enum.Material }
local biomes: { [string]: Biome } = {
	pale_hollow = { core = M.Slate, patches = M.Basalt, border = M.Concrete },
	rune_sanctum = { core = M.Ice, patches = M.Slate, border = M.Rock },
	aura_shrine = { core = M.Basalt, patches = M.Concrete, border = M.Asphalt },
	hub_2 = { core = M.Slate, patches = M.Concrete, border = M.Basalt },
	storm_spire = { core = M.Concrete, patches = M.Basalt, border = M.Slate },
	starfall_isle = { core = M.Concrete, patches = M.Salt, border = M.Slate },
	twilight_field = { core = M.Ice, patches = M.Basalt, border = M.Slate },
	lunar_crater = { core = M.Salt, patches = M.Slate, border = M.Rock },
	comet_reach = { core = M.Glacier, patches = M.Ice, border = M.Slate },
	rift = { core = M.Basalt, patches = M.Asphalt, border = M.Rock },
	hub_3 = { core = M.Basalt, patches = M.Ice, border = M.Slate },
	astral_field = { core = M.Ice, patches = M.Glacier, border = M.Slate },
	solar_array = { core = M.Concrete, patches = M.Salt, border = M.Slate },
	nebula_drift = { core = M.Basalt, patches = M.Concrete, border = M.Slate },
	void_singularity = { core = M.Asphalt, patches = M.Basalt, border = M.Slate },
	constellation_peak = { core = M.Salt, patches = M.Glacier, border = M.Slate },
}

local districts: { { Layout.Island } } = { {}, {}, {} }
for _, island in Layout.islands() do
	table.insert(districts[island.floor], island)
end

function Palette.apply(terrain: Terrain)
	for material, color in colors do
		terrain:SetMaterialColor(material, color)
	end
end

function Palette.surface(floor: number, x: number, z: number, inset: number): Enum.Material
	-- Warp the color domains independently so the native blend never traces
	-- a straight sector boundary. This noise is stable across voxel chunks.
	local warpX = x + math.noise(x / 67 + floor, z / 67) * 54
	local warpZ = z + math.noise(x / 67 - 3.1, z / 67 + floor) * 54
	local patches = math.noise(x / 31 + 1.8, z / 31 - floor, floor * 0.55)
	local rim = 11 + math.noise(x / 28 + floor, z / 28 + 4.6) * 11
	if inset < rim then
		return if patches > 0.14 then M.Slate else M.Rock
	end
	local chosen, second = districts[floor][1], districts[floor][1]
	local distance, other = math.huge, math.huge
	for _, island in districts[floor] do
		local dx, dz = warpX - island.center.X, warpZ - island.center.Z
		local score = math.sqrt(dx * dx + dz * dz) - island.radius * 0.47
		if score < distance then
			second = chosen
			chosen, distance, other = island, score, distance
		elseif score < other then
			second, other = island, score
		end
	end
	local basin = Layout.basin(floor)
	local dx, dz = x - basin.center.X, z - basin.center.Z
	if dx * dx + dz * dz < (basin.radius + 9 + patches * 7) ^ 2 then
		return if floor == 1 then M.Basalt elseif floor == 2 then M.Slate else M.Asphalt
	end
	local biome = biomes[chosen.id]
	local separation = other - distance
	local blend = math.noise(x / 22 - 3.2, z / 22 + floor * 0.6, 0.53)
	local drift = if chosen.id < second.id then blend else -blend
	if separation < 7 and math.abs(blend) > 0.26 then
		return biome.border
	elseif separation < drift * 28 then
		biome = biomes[second.id]
	end
	return if patches > 0.14 then biome.patches else biome.core
end

return Palette
