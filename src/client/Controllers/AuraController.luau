--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Aura = require(ReplicatedStorage.Shared.Effects.Aura)
local Motion = require(ReplicatedStorage.Shared.Effects.Motion)

local AuraController = {}
local MAX_FULL_REMOTE_AURAS = 3
local fullRemoteAuras = 0

type Record = {
	character: Model?,
	title: string?,
	distant: boolean?,
	fullRemote: boolean?,
	root: BasePart?,
	cleanup: (() -> ())?,
	playerConnections: { RBXScriptConnection },
	rigConnections: { RBXScriptConnection },
}

local function clear(record: Record)
	local cleanup = record.cleanup
	if cleanup then
		cleanup()
		record.cleanup = nil
	end
	record.title = nil
	record.distant = nil
	if record.fullRemote then
		fullRemoteAuras -= 1
		record.fullRemote = nil
	end
end

local function disconnect(connections: { RBXScriptConnection })
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

function AuraController.init() end

function AuraController.start()
	local StateController = require(script.Parent.StateController)
	local localPlayer = Players.LocalPlayer
	local records: { [Player]: Record } = {}
	local hideOthers = false
	local reduced = false

	local function refresh(player: Player, record: Record)
		local character = record.character
		local title = player:GetAttribute("Title")
		local root = record.root
		local camera = Workspace.CurrentCamera
		local visible = player == localPlayer
		local distant = false
		if not visible and not hideOthers and root and camera then
			local cutoff = if record.cleanup then 152 else 132
			local offset = camera.CFrame.Position - root.Position
			local distance = offset:Dot(offset)
			local fullDetail = if record.distant == false then 52 else 40
			visible = distance < cutoff * cutoff
			distant = distance > fullDetail * fullDetail
				or (not record.fullRemote and fullRemoteAuras >= MAX_FULL_REMOTE_AURAS)
		end
		if
			not character
			or not root
			or character.Parent == nil
			or typeof(title) ~= "string"
			or title == ""
			or not visible
		then
			clear(record)
			return
		end
		if record.title ~= title or record.distant ~= distant then
			clear(record)
			record.cleanup = if distant
				then Aura.applyDistant(character, title)
				else Aura.apply(character, title)
			record.title = title
			record.distant = distant
			if player ~= localPlayer and not distant and not reduced then
				record.fullRemote = true
				fullRemoteAuras += 1
			end
		end
	end

	local function handlePlayer(player: Player)
		if records[player] then
			return
		end
		local record: Record = { playerConnections = {}, rigConnections = {} }
		records[player] = record
		local function attach(character: Model?)
			clear(record)
			disconnect(record.rigConnections)
			record.character = character
			record.root = nil
			if not character then
				return
			end
			local function update()
				local root = character:FindFirstChild("HumanoidRootPart")
				local usable = if root and root:IsA("BasePart") then root else nil
				if usable ~= record.root then
					clear(record)
					record.root = usable
				end
				refresh(player, record)
			end
			local function rigPart(instance: Instance)
				if
					instance.Name == "HumanoidRootPart"
					or instance.Name == "Head"
					or instance:IsA("Humanoid")
				then
					clear(record)
					update()
				end
			end
			table.insert(record.rigConnections, character.ChildAdded:Connect(rigPart))
			table.insert(record.rigConnections, character.ChildRemoved:Connect(rigPart))
			table.insert(record.rigConnections, character.AncestryChanged:Connect(update))
			update()
		end
		table.insert(record.playerConnections, player.CharacterAdded:Connect(attach))
		table.insert(
			record.playerConnections,
			player.CharacterRemoving:Connect(function(character)
				if record.character == character then
					attach(nil)
				end
			end)
		)
		table.insert(
			record.playerConnections,
			player:GetAttributeChangedSignal("Title"):Connect(function()
				refresh(player, record)
			end)
		)
		attach(player.Character)
	end

	local function untrack(player: Player)
		local record = records[player]
		if record then
			records[player] = nil
			disconnect(record.playerConnections)
			disconnect(record.rigConnections)
			clear(record)
		end
	end

	local function readSettings()
		local snapshot = StateController.get()
		if not snapshot then
			return
		end
		local settings = snapshot.data.settings
		local rebuild = reduced ~= settings.reducedEffects
		if not rebuild and hideOthers == settings.hideOtherAuras then
			return
		end
		hideOthers = settings.hideOtherAuras
		reduced = settings.reducedEffects
		Motion.setReducedEffects(reduced)
		for player, record in records do
			if rebuild then
				clear(record)
			end
			refresh(player, record)
		end
	end

	readSettings()
	local changed = StateController.changed:Connect(readSettings)
	local added = Players.PlayerAdded:Connect(handlePlayer)
	local removing = Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		handlePlayer(player)
	end

	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.24 then
			return
		end
		elapsed = 0
		for player, record in records do
			if player ~= localPlayer then
				refresh(player, record)
			end
		end
	end)

	script.Destroying:Once(function()
		changed:Disconnect()
		added:Disconnect()
		removing:Disconnect()
		heartbeat:Disconnect()
		for player in records do
			untrack(player)
		end
	end)
end

return AuraController
