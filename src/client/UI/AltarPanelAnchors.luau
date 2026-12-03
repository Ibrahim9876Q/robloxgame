--!strict
-- Refs 14–15 put the 12x9 stud panels on either side of the crystal,
-- with the odds floating over it. Visual measurements live in AltarPanels.

local Layout = require(script.Parent.AltarPanelLayout)
local Scope = require(script.Parent.Scope)
local WorldContext = require(script.Parent.WorldContext)

local Anchors = {}
local BOARD_RANGE = 120
local ODDS_HEIGHT = 4.4
local CRYSTAL_GAP = 0.6
Anchors.ODDS_SIZE = UDim2.fromScale(6.5, ODDS_HEIGHT)

local function nearby(part: BasePart, anchor: BasePart): boolean
	return (part.Position - anchor.Position).Magnitude - part.Size.Magnitude * 0.5 <= BOARD_RANGE
end

function Anchors.placePanel(
	anchor: BasePart,
	sign: BasePart,
	content: Frame,
	right: boolean,
	scope: Scope.Scope
)
	local parts: { [BasePart]: { RBXScriptConnection } } = {}
	local queued = false
	local alive = true
	local function place()
		local bounds: { Layout.Bounds } = {}
		for part in parts do
			if nearby(part, anchor) then
				table.insert(bounds, { frame = part.CFrame, size = part.Size })
			end
		end
		local radius = anchor:GetAttribute("Radius")
		local left, rightFrame = Layout.place(
			anchor.CFrame,
			if typeof(radius) == "number"
				then radius
				else math.max(anchor.Size.X, anchor.Size.Z) * 0.5,
			bounds
		)
		local frame = if right then rightFrame else left
		if frame then
			sign.CFrame = frame
		end
		-- A blocked side stays hidden until a board moves or streams out.
		content.Visible = frame ~= nil
	end
	local function queue()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				if alive then
					place()
				end
			end)
		end
	end
	local function track(instance: Instance)
		if instance:IsA("BasePart") and not parts[instance] then
			local part = instance
			local wasNearby = nearby(part, anchor)
			local function changed()
				local isNearby = nearby(part, anchor)
				if wasNearby or isNearby then
					queue()
				end
				wasNearby = isNearby
			end
			-- Board geometry is anchored. Reposition on edits and streaming events.
			parts[part] = {
				part:GetPropertyChangedSignal("CFrame"):Connect(changed),
				part:GetPropertyChangedSignal("Size"):Connect(changed),
			}
		end
	end
	local function untrack(part: BasePart)
		local connections = parts[part]
		if connections then
			for _, connection in connections do
				connection:Disconnect()
			end
			parts[part] = nil
		end
	end
	for _, name in { "Boards", "InfoBoards" } do
		local folder = WorldContext.folder(name)
		if folder then
			for _, instance in folder:GetDescendants() do
				track(instance)
			end
			scope.add(folder.DescendantAdded:Connect(function(instance)
				if instance:IsA("BasePart") then
					track(instance)
					if nearby(instance, anchor) then
						queue()
					end
				end
			end))
			scope.add(folder.DescendantRemoving:Connect(function(instance)
				if instance:IsA("BasePart") then
					untrack(instance)
					if nearby(instance, anchor) then
						queue()
					end
				end
			end))
		end
	end
	scope.add(anchor:GetPropertyChangedSignal("CFrame"):Connect(queue))
	scope.add(anchor:GetAttributeChangedSignal("Radius"):Connect(queue))
	scope.onDestroy(function()
		alive = false
		for part in parts do
			untrack(part)
		end
	end)
	place()
end

local function crystalOffset(model: Model, anchor: BasePart): Vector3?
	local center: Vector3? = nil
	local top = -math.huge
	for _, part in model:GetDescendants() do
		local role = part:GetAttribute("KitEffect")
		if
			part:IsA("BasePart")
			and (role == "Crystal" or role == "Facet" or part.Name == "CrystalFacet")
		then
			local frame, size = part.CFrame, part.Size
			local extent = (
				math.abs(frame.RightVector.Y) * size.X
				+ math.abs(frame.UpVector.Y) * size.Y
				+ math.abs(frame.LookVector.Y) * size.Z
			) * 0.5
			top = math.max(top, frame.Position.Y + extent)
			if role == "Crystal" then
				center = frame.Position
			end
		end
	end
	if not center then
		return nil
	end
	return Vector3.new(center.X, top + CRYSTAL_GAP + ODDS_HEIGHT / 2, center.Z) - anchor.Position
end

local function hideNameplate(model: Model): () -> ()
	local sign = model:FindFirstChild("Altar Name")
	local inlay = model:FindFirstChild("Sign Inlay")
	local lettering = sign and sign:FindFirstChildWhichIsA("SurfaceGui")
	local signFade = if sign and sign:IsA("BasePart") then sign.LocalTransparencyModifier else nil
	local inlayFade = if inlay and inlay:IsA("BasePart")
		then inlay.LocalTransparencyModifier
		else nil
	local letteringEnabled = if lettering then lettering.Enabled else nil
	if sign and sign:IsA("BasePart") then
		sign.LocalTransparencyModifier = 1
	end
	if inlay and inlay:IsA("BasePart") then
		inlay.LocalTransparencyModifier = 1
	end
	if lettering then
		lettering.Enabled = false
	end
	return function()
		if sign and sign:IsA("BasePart") and signFade then
			sign.LocalTransparencyModifier = signFade
		end
		if inlay and inlay:IsA("BasePart") and inlayFade then
			inlay.LocalTransparencyModifier = inlayFade
		end
		if lettering and letteringEnabled ~= nil then
			lettering.Enabled = letteringEnabled
		end
	end
end

function Anchors.watchCrystal(
	anchor: BasePart,
	altarName: string,
	scope: Scope.Scope
): (boolean) -> Vector3
	local fallback = Vector3.yAxis * (9.5 + CRYSTAL_GAP + ODDS_HEIGHT / 2)
	local offset = fallback
	local model: Model? = nil
	local restore: (() -> ())? = nil
	local retryAt = 0
	local function restoreNameplate()
		if restore then
			restore()
			restore = nil
		end
	end
	scope.onDestroy(restoreNameplate)
	return function(showAltarUi)
		if not showAltarUi then
			restoreNameplate()
			return offset
		end
		if not model or not model.Parent then
			restoreNameplate()
			local now = os.clock()
			if now >= retryAt then
				retryAt = now + 0.75
				local geometry = WorldContext.folder("Geometry")
				local instance = geometry and geometry:FindFirstChild(altarName, true)
				model = if instance and instance:IsA("Model") then instance else nil
				offset = if model then crystalOffset(model, anchor) or fallback else fallback
			end
		end
		if model and model.Parent and not restore then
			restore = hideNameplate(model)
		end
		return offset
	end
end

return Anchors
