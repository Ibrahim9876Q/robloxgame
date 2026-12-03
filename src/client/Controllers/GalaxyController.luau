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
local Space = require(Shared.Effects.Space)
local Types = require(Shared.Types)

local STARDUST: Types.CurrencyId = "stardust"

type GalaxyChange = Types.GalaxyState & {
	evolved: boolean,
	quasar: Types.BigNum?,
	stardustSpent: Types.BigNum?,
}

local CHECK_INTERVAL = 0.1
local FEED_INTERVAL = 0.3
local MAX_VISUAL_FEED = 1e6

local GalaxyController = {}
local anchor: BasePart? = nil
local handle: Space.GalaxyHandle? = nil
local galaxy: Types.GalaxyState? = nil

local function render(visual: Space.GalaxyHandle, value: Types.GalaxyState)
	local stage = Config.Space.GALAXY_STAGES[value.stage]
	local progress = 1
	if value.level < stage.maxLevel then
		progress = math.clamp(
			BigNum.toNumber(BigNum.div(value.xp, Formulas.galaxyLevelXp(value.stage, value.level))),
			0,
			1
		)
	end
	visual.setState(value.stage, value.level, progress)
end

local function update(value: Types.GalaxyState)
	local current = galaxy
	if current then
		-- State snapshots and explicit gameplay events use different remotes.
		-- Ignore a snapshot that describes an earlier point in the progression.
		if
			value.stage < current.stage
			or (
				value.stage == current.stage
				and (
					value.level < current.level
					or (value.level == current.level and BigNum.lte(value.xp, current.xp))
				)
			)
		then
			return
		end
	end
	galaxy = value
	if handle then
		render(handle, value)
	end
end

function GalaxyController.init()
	local state = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)
	local changed = state.changed:Connect(function(snapshot)
		update(snapshot.data.galaxy)
	end)
	local received = Net.event("GalaxyChanged").OnClientEvent:Connect(function(event: GalaxyChange)
		update(event)
		local visual = handle
		if not visual then
			return
		end
		if event.evolved then
			visual.evolve(event.stage)
		else
			local root = character.getRoot(Players.LocalPlayer.Character)
			if root and event.stardustSpent and event.stardustSpent.m > 0 then
				local amount = BigNum.toNumber(event.stardustSpent)
				visual.feed(root.Position, math.clamp(amount, 1, MAX_VISUAL_FEED))
			end
		end
	end)
	script.Destroying:Once(function()
		changed:Disconnect()
		received:Disconnect()
		if handle then
			handle.destroy()
			handle = nil
		end
	end)
end

function GalaxyController.start()
	local state = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)
	local world = Workspace:WaitForChild("World")
	local feed = Net.event("FeedGalaxy")
	local lastFeed = -math.huge
	local elapsed = CHECK_INTERVAL
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK_INTERVAL then
			return
		end
		elapsed %= CHECK_INTERVAL
		local folder = world:FindFirstChild("Galaxy")
		local core = folder and folder:FindFirstChild("Core")
		if core ~= anchor then
			if handle then
				handle.destroy()
				handle = nil
			end
			anchor = if core and core:IsA("BasePart") then core else nil
			if anchor then
				local visual = Space.galaxy(anchor)
				handle = visual
				if galaxy then
					render(visual, galaxy)
				end
			end
		end

		local snapshot = state.get()
		local value = galaxy
		if
			not snapshot
			or not value
			or not snapshot.data.zones.starfall_isle
			or snapshot.data.currencies[STARDUST].m <= 0
			or value.level >= Config.Space.GALAXY_STAGES[value.stage].maxLevel
		then
			return
		end
		local now = os.clock()
		if now - lastFeed >= FEED_INTERVAL then
			local pads = world:FindFirstChild("Pads")
			local pad = pads and pads:FindFirstChild("GalaxyFeed")
			local root = character.getRoot(Players.LocalPlayer.Character)
			if root and pad and pad:IsA("BasePart") and character.isStandingOnPad(root, pad) then
				lastFeed = now
				feed:FireServer()
			end
		end
	end)
	script.Destroying:Once(function()
		heartbeat:Disconnect()
	end)
end

return GalaxyController
