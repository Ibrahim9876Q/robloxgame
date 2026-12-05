--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(Shared.Config)
local LunarMining = require(Shared.LunarMining)
local Net = require(Shared.Net)
local MoonOre = require(Shared.Effects.MoonOre)
local Effects = require(Shared.Effects.Space)
local UI = script.Parent.Parent.UI
local Gui = require(UI.Components.Gui)
local Kit = require(UI.Kit)

local Space = Config.Space
local DETAIL_INTERVAL = 0.12
local RENDER_RANGE = 125

type Visual = { pivot: BasePart, anchor: BasePart, prompt: ProximityPrompt }

local MoonController = {}

local function pivot(name: string, frame: CFrame, parent: Instance, anchored: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one
	part.Anchored = anchored
	part.Massless = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = frame
	part.Parent = parent
	return part
end

function MoonController.init() end

function MoonController.start()
	local state = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen, uiRoot = Gui.screen(playerGui, "LunarOre", 12)
	screen.Enabled = false
	local label = Kit.text(uiRoot, "", {
		position = UDim2.fromScale(0.25, 0.76),
		size = UDim2.fromScale(0.5, 0.044),
		textSize = 21,
		colors = { Color3.fromRGB(243, 251, 255), Color3.fromRGB(153, 208, 255) },
		stroke = 1.8,
	})
	local folder = Instance.new("Folder")
	folder.Name = "LocalMoonNodes"
	folder.Parent = Workspace
	local nodes: { [number]: boolean } = {}
	local visuals: { [number]: Visual } = {}
	local carried = 0
	local cargo: BasePart? = nil
	local cargoRoot: BasePart? = nil
	local mine = Net.event("MineNode")
	local names: { string } = table.create(Space.MOON_NODE_COUNT)
	for id = 1, Space.MOON_NODE_COUNT do
		names[id] = "Node" .. id
	end

	local function remove(id: number)
		local visual = visuals[id]
		if visual then
			visuals[id] = nil
			visual.pivot:Destroy()
		end
	end

	local changes = Net.event("MoonNodes").OnClientEvent
		:Connect(function(batch: { LunarMining.NodeUpdate }, ore: number)
			carried = ore
			label.Text = `Moon Ore {ore}/{Space.MOON_CARRY_CAPACITY}  ·  Deposit at the refinery`
			for _, entry in batch do
				nodes[entry.id] = entry.available
				if not entry.available then
					local visual = visuals[entry.id]
					if visual then
						Effects.mineBreak(visual.pivot)
						remove(entry.id)
					end
				end
			end
		end)

	local elapsed = DETAIL_INTERVAL
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < DETAIL_INTERVAL then
			return
		end
		elapsed %= DETAIL_INTERVAL
		local snapshot = state.get()
		local unlocked = snapshot ~= nil and snapshot.data.zones.lunar_crater == true
		local root = character.getRoot(player.Character)
		local showCargo = unlocked and root ~= nil and carried > 0
		screen.Enabled = showCargo
		if cargo and (not showCargo or cargoRoot ~= root) then
			cargo:Destroy()
			cargo, cargoRoot = nil, nil
		end
		if showCargo and not cargo and root then
			local item =
				pivot("Carried Moon Ore", root.CFrame * CFrame.new(0, -0.65, 1.2), folder, false)
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, item
			weld.Parent = item
			MoonOre.mount(item, CFrame.identity, 0.42)
			cargo, cargoRoot = item, root
		end

		local world = Workspace:FindFirstChild("World")
		local moon = world and world:FindFirstChild("Moon")
		local refinery = moon and moon:FindFirstChild("Refinery")
		local deposit = refinery and refinery:FindFirstChild("RefineOre")
		if deposit and deposit:IsA("ProximityPrompt") then
			deposit.Enabled = showCargo
		end
		local camera = Workspace.CurrentCamera
		for id, available in nodes do
			local anchor = moon and moon:FindFirstChild(names[id])
			local visual = visuals[id]
			if
				not unlocked
				or not available
				or not anchor
				or not anchor:IsA("BasePart")
				or not camera
				or (camera.CFrame.Position - anchor.Position).Magnitude > RENDER_RANGE
			then
				remove(id)
				continue
			end
			if not visual or visual.anchor ~= anchor then
				remove(id)
				local point = anchor.CFrame * CFrame.new(0, anchor.Size.Y / 2, 0)
				local item = pivot("Moon Ore", point, folder, true)
				MoonOre.mount(item, CFrame.identity, 1)
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = "Pick up ore"
				prompt.ObjectText = "Moon Rock"
				prompt.MaxActivationDistance = Space.MINE_RANGE
				prompt.RequiresLineOfSight = false
				prompt.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally
				prompt.Triggered:Connect(function()
					mine:FireServer(id)
				end)
				prompt.Parent = item
				local nextVisual: Visual = { pivot = item, anchor = anchor, prompt = prompt }
				visuals[id] = nextVisual
				visual = nextVisual
			end
			visual.prompt.Enabled = carried < Space.MOON_CARRY_CAPACITY
			visual.prompt.HoldDuration = if snapshot
				then snapshot.stats.space.mineInterval
				else Space.BASE_MINE_INTERVAL
		end
	end)

	script.Destroying:Once(function()
		changes:Disconnect()
		heartbeat:Disconnect()
		screen:Destroy()
		folder:Destroy()
	end)
end

return MoonController
