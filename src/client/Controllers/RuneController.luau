--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Workspace = game:GetService("Workspace")

local Config = require(Shared.Config)
local Effects = require(Shared.Effects)
local Net = require(Shared.Net)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local Character = require(script.Parent.CharacterController)
local ScreenShake = require(script.Parent.Parent.UI.ScreenShake)

export type Gain = { runeId: string, amount: number }
type Opened = { altar: Types.RuneAltarId, counts: { [string]: number } }

local EFFECT_INTERVAL = 0.25
local RADIUS_TOLERANCE = 3
local runeById: { [string]: Types.RuneDef } = {}
for _, rune in Config.Runes do
	runeById[rune.id] = rune
end

local RuneController = {
	feed = Signal.new() :: Signal.Signal<Gain>,
}

function RuneController.getActiveAltar(): Types.RuneAltarId?
	local root = Character.getRoot(Players.LocalPlayer.Character)
	local world = Workspace:FindFirstChild("World")
	local folder = world and world:FindFirstChild("RuneAltars")
	if not root or not folder then
		return nil
	end
	local nearest: Types.RuneAltarDef? = nil
	local best = math.huge
	for _, def in Config.RuneAltars do
		local part = folder:FindFirstChild(def.id)
		if part and part:IsA("BasePart") then
			local radius = part:GetAttribute("Radius")
			local distance = (root.Position - part.Position).Magnitude
			if
				typeof(radius) == "number"
				and radius > 0
				and distance <= radius + RADIUS_TOLERANCE
				and distance < best
			then
				nearest, best = def, distance
			end
		end
	end
	return if nearest then nearest.id else nil
end

function RuneController.init()
	local lastEffect = -math.huge
	local opened = Net.event("RunesOpened").OnClientEvent:Connect(function(batch: Opened)
		local rarest: Types.RuneDef? = nil
		for id, amount in batch.counts do
			local rune = runeById[id]
			if rune and rune.altar == batch.altar and amount > 0 then
				RuneController.feed:Fire({ runeId = id, amount = amount })
				if not rarest or rune.chance > rarest.chance then
					rarest = rune
				end
			end
		end
		if rarest then
			ScreenShake.rarity(rarest.order, rarest.color)
		end
		local now = os.clock()
		if
			rarest
			and now - lastEffect >= EFFECT_INTERVAL
			and RuneController.getActiveAltar() == batch.altar
		then
			lastEffect = now
			Effects.Runes.open(batch.altar, rarest.color)
		end
	end)
	script.Destroying:Once(function()
		opened:Disconnect()
		RuneController.feed:DisconnectAll()
	end)
end

function RuneController.start() end

return RuneController
