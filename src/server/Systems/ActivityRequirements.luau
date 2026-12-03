--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BigNum = require(Shared.Util.BigNum)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local NOTIFY_INTERVAL = 5
local lastNotice: { [Player]: { [string]: number } } = {}
local descriptions: { [string]: string } = {}

local function describe(requirement: Types.UnlockRequirement): string
	local amount = BigNum.format(requirement.amount)
	if requirement.kind == "galaxyLevel" then
		return "Requires Galaxy Level " .. amount
	end
	local unit = if requirement.kind == "lifetimeEssence"
		then "Essence"
		elseif requirement.kind == "ascensions" then (if requirement.amount == 1
			then "Ascension"
			else "Ascensions")
		elseif requirement.kind == "transcendences" then (if requirement.amount == 1
			then "Transcendence"
			else "Transcendences")
		else "Tree Nodes"
	return "Requires " .. amount .. " " .. unit
end

for _, zone in Config.Zones do
	if zone.requirement.kind ~= "free" then
		descriptions[zone.id] = describe(zone.requirement)
	end
end
for _, altar in Config.RuneAltars do
	if altar.requirement.kind ~= "free" then
		descriptions[altar.id] = describe(altar.requirement)
	end
end

local ActivityRequirements = {}

-- Call after validating proximity and request arguments.
function ActivityRequirements.notify(player: Player, requirementId: string, activityId: string?)
	local text = descriptions[requirementId]
	if not text then
		return
	end
	local key = activityId or requirementId
	local now = os.clock()
	local notices = lastNotice[player]
	if not notices then
		notices = {}
		lastNotice[player] = notices
	end
	if now - (notices[key] or -math.huge) >= NOTIFY_INTERVAL then
		notices[key] = now
		Net.event("Notify"):FireClient(player, { text = text, kind = "info" })
	end
end

function ActivityRequirements.init()
	local leaving = Players.PlayerRemoving:Connect(function(player)
		lastNotice[player] = nil
	end)
	script.Destroying:Once(function()
		leaving:Disconnect()
		table.clear(lastNotice)
	end)
end

return ActivityRequirements
