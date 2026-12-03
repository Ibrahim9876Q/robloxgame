--!strict
-- Studio-only QA bridge (never exists in live servers). Creates ServerStorage.DevCommand, a
-- BindableFunction that tests can invoke from the Studio command bar / MCP execute_luau:
--   ServerStorage.DevCommand:Invoke("give", "essence", 2.5, 12)   -- +2.5e12 essence (first player)
--   ServerStorage.DevCommand:Invoke("ascensions", 10)
--   ServerStorage.DevCommand:Invoke("unlockAll")
--   ServerStorage.DevCommand:Invoke("teleport", "rune_sanctum")   -- to Workspace.World.Zones/<id>
--   ServerStorage.DevCommand:Invoke("title", "starforged")        -- grant + equip
--   ServerStorage.DevCommand:Invoke("galaxy", 3, 5)
--   ServerStorage.DevCommand:Invoke("tree", "gal_core", 4)
--   ServerStorage.DevCommand:Invoke("class", "celestial")         -- grant + select
--   ServerStorage.DevCommand:Invoke("summary")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local ProfileSchema = require(Shared.ProfileSchema)

local DevService = {}

local function firstPlayer(): Player?
	return Players:GetPlayers()[1]
end

local function stateService(): typeof(require(script.Parent.StateService))
	return require(script.Parent.StateService)
end

local commands: { [string]: (Player, ...unknown) -> string } = {}

commands.give = function(player, currency: unknown, mantissa: unknown, exponent: unknown)
	local power = if exponent == nil then 0 else exponent
	if
		type(mantissa) ~= "number"
		or not (math.abs(mantissa) < math.huge)
		or type(power) ~= "number"
		or not ProfileSchema.isWhole(math.abs(power))
	then
		return "invalid amount"
	end
	for _, def in Config.Currencies do
		if def.id == currency then
			stateService().addCurrency(player, def.id, BigNum.fromParts(mantissa, power))
			return "ok"
		end
	end
	return "unknown currency"
end

commands.ascensions = function(player, n: unknown)
	if type(n) ~= "number" or not ProfileSchema.isWhole(n) then
		return "invalid ascension count"
	end
	stateService().mutate(player, function(data)
		data.ascensions = n
	end)
	return "ok"
end

commands.unlockAll = function(player)
	stateService().mutate(player, function(data)
		for _, zone in Config.Zones do
			data.zones[zone.id] = true
		end
		for _, class in Config.Classes do
			data.classes[class.id] = true
		end
	end)
	return "ok"
end

commands.galaxy = function(player, stage: unknown, level: unknown)
	if
		type(stage) ~= "number"
		or not ProfileSchema.isWhole(stage)
		or stage < 1
		or stage > #Config.Space.GALAXY_STAGES
		or type(level) ~= "number"
		or not ProfileSchema.isWhole(level)
		or level > Config.Space.GALAXY_STAGES[stage].maxLevel
	then
		return "invalid galaxy stage or level"
	end
	stateService().mutate(player, function(data)
		data.galaxy = { stage = stage, level = level, xp = BigNum.zero() }
	end)
	return "ok"
end

commands.tree = function(player, id: unknown, level: unknown)
	if type(level) ~= "number" or not ProfileSchema.isWhole(level) then
		return "invalid tree level"
	end
	for _, node in Config.Trees do
		if node.id == id and level <= node.maxLevel then
			stateService().mutate(player, function(data)
				if level == 0 then
					data.trees[node.id] = nil
				else
					data.trees[node.id] = level
				end
			end)
			return "ok"
		end
	end
	return "invalid tree node or level"
end

commands.class = function(player, id: unknown)
	for _, class in Config.Classes do
		if class.id == id then
			stateService().mutate(player, function(data)
				data.classes[class.id] = true
				data.classId = class.id
			end)
			return "ok"
		end
	end
	return "unknown class"
end

commands.title = function(player, titleId: unknown)
	if type(titleId) ~= "string" then
		return "invalid title id"
	end
	stateService().mutate(player, function(data)
		data.titles[titleId] = (data.titles[titleId] or 0) + 1
		data.equippedTitle = titleId
	end)
	return "ok"
end

commands.setting = function(player, key: unknown, value: unknown)
	if
		(
			key ~= "autoRoll"
			and key ~= "reducedEffects"
			and key ~= "hideOtherAuras"
			and key ~= "autoAscend"
		) or type(value) ~= "boolean"
	then
		return "invalid setting"
	end
	stateService().mutate(player, function(data)
		data.settings[key] = value
	end)
	return "ok"
end

commands.settings = function(player)
	local data = stateService().get(player)
	if not data then
		return "not loaded"
	end
	local parts = {}
	for key, value in data.settings do
		table.insert(parts, `{key}={tostring(value)}`)
	end
	table.sort(parts)
	return table.concat(parts, " ")
end

commands.teleport = function(player, zoneId: unknown)
	if type(zoneId) ~= "string" then
		return "invalid zone id"
	end
	local world = workspace:FindFirstChild("World")
	local zones = world and world:FindFirstChild("Zones")
	local region = zones and zones:FindFirstChild(zoneId)
	local character = player.Character
	if not (region and region:IsA("BasePart") and character) then
		return "no such zone or character"
	end
	character:PivotTo(CFrame.new(region.Position + Vector3.new(0, 8, 0)))
	return "ok"
end

commands.summary = function(player)
	local data = stateService().get(player)
	local stats = stateService().getStats(player)
	if not data or not stats then
		return "not loaded"
	end
	local parts = {}
	for id, value in data.currencies do
		table.insert(parts, `{id}={BigNum.format(value)}`)
	end
	table.sort(parts)
	return string.format(
		"%s | asc=%d tier=%d value=%s spawn=%.2fs x%d cap=%d range=%.1f",
		table.concat(parts, " "),
		data.ascensions,
		stats.essenceTier,
		BigNum.format(stats.essenceValue),
		stats.spawnInterval,
		stats.spawnAmount,
		stats.fieldCapacity,
		stats.collectRange
	)
end

-- Runs one QA command for a specific player (used by DevChat). Studio only.
function DevService.run(player: Player, command: string, ...: unknown): string
	if not RunService:IsStudio() then
		return "studio only"
	end
	local handler = commands[command]
	if not handler then
		return "unknown command " .. command
	end
	local ok, result = pcall(handler, player, ...)
	return if ok then result else "error: " .. tostring(result)
end

function DevService.init()
	if not RunService:IsStudio() then
		return
	end
	local fn = Instance.new("BindableFunction")
	fn.Name = "DevCommand"
	fn.OnInvoke = function(command: unknown, ...: unknown): string
		if type(command) ~= "string" then
			return "invalid command"
		end
		local player = firstPlayer()
		local handler = commands[command]
		if not player then
			return "no player"
		end
		if not handler then
			return "unknown command " .. tostring(command)
		end
		local ok, result = pcall(handler, player, ...)
		return if ok then result else "error: " .. tostring(result)
	end
	fn.Parent = ServerStorage
end

function DevService.start() end

return DevService
