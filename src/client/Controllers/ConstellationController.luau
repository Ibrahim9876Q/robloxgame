--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Space = require(Shared.Effects.Space)

type PadState = "idle" | "next" | "done"
type Figure = { order: { number }, progress: number, completed: boolean }
type Visual = { part: BasePart, state: PadState }

local PAD_COUNT = Config.Space.CONSTELLATION_PAD_COUNT
local CHECK_INTERVAL = 0.05
local RETRY_INTERVAL = 0.17
local ATTEMPTS_PER_STEP = 3
local COLOR = Color3.fromRGB(255, 236, 140)
local ConstellationController = {}
local pads: { [number]: Visual } = {}
local figure: Figure? = nil

local function paint(nextFigure: Figure)
	for id, visual in pads do
		local step = table.find(nextFigure.order, id)
		local state: PadState = if step and step <= nextFigure.progress
			then "done"
			elseif step == nextFigure.progress + 1 then "next"
			else "idle"
		if visual.state ~= state then
			visual.state = state
			Space.constellationPad(visual.part, state)
		end
	end
end

function ConstellationController.init()
	local character = require(script.Parent.CharacterController)
	local change = Net.event("ConstellationState").OnClientEvent:Connect(function(payload: Figure)
		figure = payload
		paint(payload)
		if payload.completed then
			local center = pads[payload.order[#payload.order]]
			local root = character.getRoot(Players.LocalPlayer.Character)
			if center then
				Space.constellationComplete(center.part.Position, COLOR)
			elseif root then
				Space.constellationComplete(root.Position, COLOR)
			end
		end
	end)
	script.Destroying:Once(function()
		change:Disconnect()
		for _, visual in pads do
			if visual.part.Parent then
				Space.constellationPad(visual.part, "idle")
			end
		end
		table.clear(pads)
	end)
end

function ConstellationController.start()
	local character = require(script.Parent.CharacterController)
	local world = Workspace:WaitForChild("World")
	local stepRemote = Net.event("StepStar")
	local names = table.create(PAD_COUNT)
	for index = 1, PAD_COUNT do
		names[index] = "Pad" .. index
	end
	local elapsed = CHECK_INTERVAL
	local lastPad = 0
	local attempts = 0
	local retryAt = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK_INTERVAL then
			return
		end
		elapsed %= CHECK_INTERVAL
		local current = figure
		if not current then
			return
		end
		local constellation = world:FindFirstChild("Constellation")
		local model = Players.LocalPlayer.Character
		local root = character.getRoot(model)
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		local grounded = humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
		local standing = 0
		local needsPaint = false
		for index = 1, PAD_COUNT do
			local part = constellation and constellation:FindFirstChild(names[index])
			if part and part:IsA("BasePart") then
				local visual = pads[index]
				if not visual or visual.part ~= part then
					pads[index] = { part = part, state = "idle" }
					Space.constellationPad(part, "idle")
					needsPaint = true
				end
				if grounded and root and character.isStandingOnPad(root, part) then
					standing = index
				end
			else
				pads[index] = nil
			end
		end
		if needsPaint then
			paint(current)
		end

		local now = os.clock()
		if standing ~= lastPad then
			lastPad = standing
			attempts = 0
			retryAt = 0
		end
		if standing ~= 0 and attempts < ATTEMPTS_PER_STEP and now >= retryAt then
			attempts += 1
			retryAt = now + RETRY_INTERVAL
			stepRemote:FireServer(standing)
		end
	end)
	script.Destroying:Once(function()
		heartbeat:Disconnect()
	end)
end

return ConstellationController
