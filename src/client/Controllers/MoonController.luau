--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Space = require(Shared.Effects.Space)

local NODE_COUNT = Config.Space.MOON_NODE_COUNT
local CHECK_INTERVAL = 0.05
local DETAIL_INTERVAL = 0.15
local RENDER_RANGE = 125

type NodeState = { id: number, hp: number, maxHp: number }
type Visual = { model: Model, anchor: BasePart, position: Vector3 }

local MoonController = {}
local nodes: { [number]: NodeState } = {}
local visuals: { [number]: Visual } = {}
local folder: Folder

function MoonController.init()
	folder = Instance.new("Folder")
	folder.Name = "LocalMoonNodes"
	folder.Parent = Workspace

	local changes = Net.event("MoonNodes").OnClientEvent:Connect(function(batch: { NodeState })
		for _, entry in batch do
			local id = entry.id
			local old = nodes[id]
			nodes[id] = entry
			local visual = visuals[id]
			if visual and old and entry.hp < old.hp then
				if entry.hp > 0 then
					Space.mineHit(visual.model, entry.hp / entry.maxHp)
				else
					visuals[id] = nil
					Space.mineBreak(visual.model)
					visual.model:Destroy()
				end
			end
		end
	end)
	script.Destroying:Once(function()
		changes:Disconnect()
		folder:Destroy()
		table.clear(visuals)
		table.clear(nodes)
	end)
end

function MoonController.start()
	local state = require(script.Parent.StateController)
	local character = require(script.Parent.CharacterController)
	local world = Workspace:WaitForChild("World")
	local mine = Net.event("MineNode")
	local names = table.create(NODE_COUNT)
	for id = 1, NODE_COUNT do
		names[id] = "Node" .. id
	end

	local lastHit = -math.huge
	local elapsed = CHECK_INTERVAL
	local detailElapsed = DETAIL_INTERVAL
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		detailElapsed += dt
		if elapsed < CHECK_INTERVAL or next(nodes) == nil then
			return
		end
		elapsed %= CHECK_INTERVAL
		local snapshot = state.get()
		local root = character.getRoot(Players.LocalPlayer.Character)
		if detailElapsed >= DETAIL_INTERVAL then
			detailElapsed %= DETAIL_INTERVAL
			local moon = world:FindFirstChild("Moon")
			local camera = Workspace.CurrentCamera
			for id, entry in nodes do
				local anchor = moon and moon:FindFirstChild(names[id])
				local visual = visuals[id]
				if
					anchor
					and anchor:IsA("BasePart")
					and entry.hp > 0
					and (
						(
							camera
							and (camera.CFrame.Position - anchor.Position).Magnitude
								<= RENDER_RANGE
						)
						or (
							root
							and (root.Position - anchor.Position).Magnitude
								<= Config.Space.MINE_RANGE
						)
					)
				then
					if not visual or visual.anchor ~= anchor then
						if visual then
							visual.model:Destroy()
						end
						local model = Space.moonNode()
						local position =
							anchor.CFrame:PointToWorldSpace(Vector3.yAxis * anchor.Size.Y / 2)
						model:PivotTo(CFrame.new(position) * anchor.CFrame.Rotation)
						model.Parent = folder
						visuals[id] = { model = model, anchor = anchor, position = position }
					end
				elseif visual then
					visual.model:Destroy()
					visuals[id] = nil
				end
			end
		end

		local now = os.clock()
		if
			not snapshot
			or not snapshot.data.zones.lunar_crater
			or now - lastHit < snapshot.stats.space.mineInterval
		then
			return
		end
		if not root then
			return
		end
		local nearestId = 0
		local nearestDistance = Config.Space.MINE_RANGE
		for id, visual in visuals do
			local distance = (visual.position - root.Position).Magnitude
			if nodes[id].hp > 0 and distance <= nearestDistance then
				nearestId, nearestDistance = id, distance
			end
		end
		if nearestId ~= 0 then
			lastHit = now
			mine:FireServer(nearestId)
		end
	end)
	script.Destroying:Once(function()
		heartbeat:Disconnect()
	end)
end

return MoonController
