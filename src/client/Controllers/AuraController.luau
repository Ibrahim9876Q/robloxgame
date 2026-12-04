--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Aura = require(ReplicatedStorage.Shared.Effects.Aura)
local ClassAura = require(ReplicatedStorage.Shared.Effects.ClassAura)
local Motion = require(ReplicatedStorage.Shared.Effects.Motion)
local Swirl = require(ReplicatedStorage.Shared.Effects.Swirl)

local AuraController = {}
local MAX_FULL_REMOTE_AURAS = 1
local fullRemoteAuras = 0

type Record = {
	character: Model?,
	title: string?,
	secondaryTitle: string?,
	secondaryEffect: Attachment?,
	class: string?,
	getPower: () -> number,
	distant: boolean?,
	fullRemote: boolean?,
	root: BasePart?,
	cleanup: (() -> ())?,
	playerConnections: { RBXScriptConnection },
	rigConnections: { RBXScriptConnection },
}

local function clearSecondary(record: Record)
	local secondaryEffect = record.secondaryEffect
	if secondaryEffect then
		secondaryEffect:Destroy()
	end
	record.secondaryEffect = nil
	record.secondaryTitle = nil
end

local function clear(record: Record)
	clearSecondary(record)
	local cleanup = record.cleanup
	if cleanup then
		cleanup()
		record.cleanup = nil
	end
	record.title = nil
	record.class = nil
	record.distant = nil
	if record.fullRemote then
		fullRemoteAuras -= 1
		record.fullRemote = nil
	end
end

local function titleAttribute(player: Player, attribute: string): string?
	local value = player:GetAttribute(attribute)
	return if typeof(value) == "string" and value ~= "" then value else nil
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
		local title = titleAttribute(player, "Title")
		local classAttribute = player:GetAttribute("Class")
		local class = if typeof(classAttribute) == "string" then classAttribute else "wanderer"
		local root = record.root
		local camera = Workspace.CurrentCamera
		local visible = player == localPlayer
		local distant = false
		if not visible and not hideOthers and root and camera then
			local localCharacter = localPlayer.Character
			local localRoot = localCharacter and localCharacter.PrimaryPart
			local cutoff = if record.cleanup then 152 else 132
			local offset = camera.CFrame.Position - root.Position
			local distance = offset:Dot(offset)
			local fullDetail = if record.distant == false then 52 else 40
			local sameFloor = not localRoot
				or Motion.floor(root.Position.Y) == Motion.floor(localRoot.Position.Y)
			visible = sameFloor and distance < cutoff * cutoff
			distant = reduced
				or distance > fullDetail * fullDetail
				or (not record.fullRemote and fullRemoteAuras >= MAX_FULL_REMOTE_AURAS)
		end
		if not character or not root or character.Parent == nil or not visible then
			clear(record)
			return
		end
		if record.title ~= title or record.class ~= class or record.distant ~= distant then
			clear(record)
			local classCleanup: () -> () = if distant or title
				then ClassAura.applyLayers(character, class, record.getPower, distant)
				else ClassAura.apply(character, class, record.getPower)
			local titleCleanup: (() -> ())? = if not title
				then nil
				elseif distant then Aura.applyDistant(character, title)
				else Aura.apply(character, title)
			record.cleanup = function()
				classCleanup()
				if titleCleanup then
					titleCleanup()
				end
			end
			record.title = title
			record.class = class
			record.distant = distant
			if player ~= localPlayer and not distant and not reduced then
				record.fullRemote = true
				fullRemoteAuras += 1
			end
		end
		local secondary = if title
				and not distant
				and not reduced
			then titleAttribute(player, "TitleSecondary")
			else nil
		if secondary == title then
			secondary = nil
		end
		if record.secondaryTitle ~= secondary then
			clearSecondary(record)
			if secondary then
				record.secondaryEffect = Aura.applySecondary(character, root, secondary)
				record.secondaryTitle = secondary
			end
		end
	end

	local function handlePlayer(player: Player)
		if records[player] then
			return
		end
		local record: Record = {
			playerConnections = {},
			rigConnections = {},
			getPower = function()
				local value = player:GetAttribute("AuraPower")
				return if typeof(value) == "number" and value == value then value else 0
			end,
		}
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
					or instance.Name == "UpperTorso"
					or instance.Name == "Torso"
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
		for _, attribute in { "Title", "TitleSecondary", "Class" } do
			table.insert(
				record.playerConnections,
				player:GetAttributeChangedSignal(attribute):Connect(function()
					refresh(player, record)
				end)
			)
		end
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
	local cleanupSwirls = Swirl.start()
	local changed = StateController.changed:Connect(readSettings)
	local added = Players.PlayerAdded:Connect(handlePlayer)
	local removing = Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		handlePlayer(player)
	end

	Motion.watch(script, 4, function()
		for player, record in records do
			if player ~= localPlayer then
				refresh(player, record)
			end
		end
	end)

	script.Destroying:Once(function()
		cleanupSwirls()
		changed:Disconnect()
		added:Disconnect()
		removing:Disconnect()
		Motion.unwatch(script)
		for player in records do
			untrack(player)
		end
	end)
end

return AuraController
