--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Space = require(Shared.Effects.Space)

type CometEvent = {
	id: number,
	phase: "incoming" | "landed" | "claimed" | "faded",
	position: Vector3,
	at: number,
	by: Player?,
}
type Comet = {
	position: Vector3,
	expires: number,
	incoming: Model?,
	impact: Model?,
	marker: BasePart,
	label: TextLabel,
	landed: boolean,
}

local CHECK_INTERVAL = 0.15
local MARKER_RANGE = 260
local ACCENT = Color3.fromRGB(142, 233, 255)
local CometController = {}
local folder: Folder
local comets: { [number]: Comet } = {}

local function makeMarker(position: Vector3): (BasePart, TextLabel)
	local marker = Instance.new("Part")
	marker.Name = "CometTarget"
	marker.Size = Vector3.one
	marker.Anchored = true
	marker.Transparency = 1
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.Position = position

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(13, 2.3)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * 6
	gui.MaxDistance = MARKER_RANGE
	gui.AlwaysOnTop = true
	gui.Parent = marker

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextColor3 = ACCENT
	label.TextStrokeTransparency = 0.25
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	local textSize = Instance.new("UITextSizeConstraint")
	textSize.MaxTextSize = 20
	textSize.Parent = label
	marker.Parent = folder
	return marker, label
end

local function remove(id: number, claimed: boolean)
	local comet = comets[id]
	if not comet then
		return
	end
	comets[id] = nil
	comet.marker:Destroy()
	if comet.incoming then
		comet.incoming:Destroy()
	end
	if comet.impact then
		if claimed then
			Space.cometClaim(comet.impact)
		else
			comet.impact:Destroy()
		end
	end
end

function CometController.init()
	folder = Instance.new("Folder")
	folder.Name = "LocalComets"
	folder.Parent = Workspace
	local events = Net.event("CometEvent").OnClientEvent:Connect(function(payload: CometEvent)
		local id = payload.id
		local phase = payload.phase
		if phase == "claimed" then
			if payload.by == nil or payload.by == Players.LocalPlayer then
				remove(id, true)
			end
			return
		elseif phase == "faded" then
			remove(id, false)
			return
		end

		local comet = comets[id]
		if not comet then
			local marker, label = makeMarker(payload.position)
			comet = {
				position = payload.position,
				expires = payload.at + Config.Space.COMET_LIFETIME,
				marker = marker,
				label = label,
				incoming = nil,
				impact = nil,
				landed = false,
			}
			comets[id] = comet
		end
		if phase == "incoming" then
			comet.label.Text = "COMET LANDING SITE"
			if payload.at > Workspace:GetServerTimeNow() and not comet.incoming then
				local incoming = Space.cometIncoming(comet.position, payload.at)
				incoming.Parent = folder
				comet.incoming = incoming
			end
		elseif not comet.landed then
			comet.landed = true
			comet.incoming = nil -- the incoming effect owns its cleanup
			comet.label.Text = "COMET SHARDS"
			local impact = Space.cometImpact(comet.position)
			impact.Parent = folder
			comet.impact = impact
		end
	end)
	script.Destroying:Once(function()
		events:Disconnect()
		folder:Destroy()
		table.clear(comets)
	end)
end

function CometController.start()
	local character = require(script.Parent.CharacterController)
	local claim = Net.event("ClaimComet")
	local elapsed = CHECK_INTERVAL
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK_INTERVAL or next(comets) == nil then
			return
		end
		elapsed %= CHECK_INTERVAL
		local now = Workspace:GetServerTimeNow()
		local root = character.getRoot(Players.LocalPlayer.Character)
		local nearestId = 0
		local nearestDistance = Config.Space.COMET_CLAIM_RANGE
		for id, comet in comets do
			if now >= comet.expires then
				remove(id, false)
			elseif comet.landed and root then
				local distance = (root.Position - comet.position).Magnitude
				if distance <= nearestDistance then
					nearestId, nearestDistance = id, distance
				end
			end
		end
		if nearestId ~= 0 then
			claim:FireServer(nearestId)
		end
	end)
	script.Destroying:Once(function()
		heartbeat:Disconnect()
	end)
end

return CometController
