--!strict
-- Studio-only QA bridge (never exists in live servers). Creates ServerStorage.DevCommand, a
-- BindableFunction that tests can invoke from the Studio command bar / MCP execute_luau:
--   ServerStorage.DevCommand:Invoke("give", "essence", 2.5, 12)   -- +2.5e12 essence (first player)
--   ServerStorage.DevCommand:Invoke("ascensions", 10)
--   ServerStorage.DevCommand:Invoke("unlockAll")
--   ServerStorage.DevCommand:Invoke("teleport", "rune_sanctum")   -- to Workspace.World.Zones/<id>
--   ServerStorage.DevCommand:Invoke("title", "starforged")        -- grant + equip
--   ServerStorage.DevCommand:Invoke("summary")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)

local DevService = {}

local function firstPlayer(): Player?
	return Players:GetPlayers()[1]
end

local function stateService(): any
	return require(script.Parent:WaitForChild("StateService")) :: any
end

local commands: { [string]: (Player, ...any) -> any } = {}

commands.give = function(player, currency: string, mantissa: number, exponent: number?)
	stateService().addCurrency(player, currency, BigNum.fromParts(mantissa, exponent or 0))
	return "ok"
end

commands.ascensions = function(player, n: number)
	stateService().mutate(player, function(data)
		data.ascensions = n
	end)
	player:SetAttribute("EssenceTier", nil)
	return "ok"
end

commands.unlockAll = function(player)
	stateService().mutate(player, function(data)
		for _, zone in Config.Zones do
			data.zones[zone.id] = true
		end
	end)
	return "ok"
end

commands.title = function(player, titleId: string)
	stateService().mutate(player, function(data)
		data.titles[titleId] = (data.titles[titleId] or 0) + 1
		data.equippedTitle = titleId
	end)
	return "ok"
end

commands.setting = function(player, key: string, value: boolean)
	stateService().mutate(player, function(data)
		(data.settings :: any)[key] = value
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

commands.teleport = function(player, zoneId: string)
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

function DevService.init()
	if not RunService:IsStudio() then
		return
	end
	local fn = Instance.new("BindableFunction")
	fn.Name = "DevCommand"
	fn.OnInvoke = function(command: string, ...: any): any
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
