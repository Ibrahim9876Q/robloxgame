--!strict
-- Phase 10 review aerials show dark slabs on floors 2 and 3. The far plate
-- covers 96% of the face, with an RGB (12,10,14) fill and a 4 px accent rim
-- on an 18 px/stud canvas. A single Montserrat title fills the middle half.
local BoardViews = require(script.Parent.BoardViews)
local Budget = require(script.Parent.WorldGuiBudget)
local Gui = require(script.Parent.Components.Gui)
local InfoText = require(script.Parent.InfoText)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local WorldPanels = require(script.Parent.WorldPanels)

local BoardPlates = {}
local range = Budget.BOARD_RANGE
local defaultTitleColor = Color3.fromRGB(222, 224, 245)
local achievementColor = Color3.fromRGB(244, 66, 170)

local function metadata(anchor: BasePart, isInfo: boolean): (string, Color3)
	if isInfo then
		local info = InfoText[anchor.Name]
		if info then
			return string.upper(info.title), info.accent
		end
	else
		local board = BoardViews[anchor.Name]
		if board then
			return board.name, board.accent
		end
		if anchor.Name == "Achievements" then
			return "ACHIEVEMENTS", achievementColor
		end
	end
	local trim = anchor:FindFirstChild("Rail Inlay") or anchor:FindFirstChild("Info Inlay")
	local accent = if trim and trim:IsA("BasePart") then trim.Color else defaultTitleColor
	local floor = anchor:GetAttribute("Floor")
	if typeof(floor) == "number" then
		return string.format("FLOOR %d DIRECTORY", floor), accent
	end
	local title = anchor.Name:gsub("(%l)(%u)", "%1 %2"):gsub("_", " ")
	return string.upper(title), accent
end

local function mount(anchor: BasePart, isInfo: boolean): SurfaceGui
	local title, accent = metadata(anchor, isInfo)
	local surface = WorldPanels.surface("Plate_" .. anchor.Name, anchor)
	surface.Enabled = false
	surface.PixelsPerStud = 18
	surface.MaxDistance = range
	local panel =
		Gui.frame(surface, "Plate", UDim2.fromScale(0.96, 0.94), UDim2.fromScale(0.02, 0.03))
	panel.BackgroundColor3 = Color3.fromRGB(12, 10, 14)
	panel.BackgroundTransparency = 0
	Gui.stroke(panel, accent, 4, 0.06)
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.9, 0.52)
	label.Position = UDim2.fromScale(0.05, 0.24)
	label.FontFace = Kit.font()
	label.Text = title
	label.TextScaled = true
	label.TextColor3 = Theme.readable(accent)
	label.TextStrokeTransparency = 0.34
	label.Parent = panel
	return surface
end

local function withinDrawRange(surface: LayerCollector, distance: number): boolean
	return surface.Enabled
		and (
			not surface:IsA("SurfaceGui")
			or surface.MaxDistance == 0
			or distance <= surface.MaxDistance
		)
end

function BoardPlates.new(playerGui: PlayerGui)
	local mounted: { [BasePart]: SurfaceGui } = {}
	local covered: { [BasePart]: LayerCollector? } = {}
	local viewPosition: Vector3? = nil
	local function remove(anchor: BasePart)
		local plate = mounted[anchor]
		if plate then
			mounted[anchor] = nil
			Budget.detach(plate)
		end
	end
	local function updateFolder(
		folder: Instance?,
		isInfo: boolean,
		position: Vector3,
		camera: Vector3
	)
		if not folder then
			return
		end
		for _, child in folder:GetChildren() do
			if not child:IsA("BasePart") then
				continue
			end
			local fromCamera = camera - child.Position
			local cameraDistance = fromCamera.Magnitude
			if cameraDistance > range and (position - child.Position).Magnitude > range then
				remove(child)
				continue
			end
			local existing: SurfaceGui? = mounted[child]
			local plate: SurfaceGui
			if existing then
				plate = existing
			else
				local created = mount(child, isInfo)
				if not Budget.attach(created, playerGui, child, position, true) then
					created:Destroy()
					continue
				end
				mounted[child], plate = created, created
			end
			-- The same plate serves both sides. Only the front shares the detailed GUI.
			local front = child.CFrame.LookVector:Dot(fromCamera) >= 0
			local face = if front then Enum.NormalId.Front else Enum.NormalId.Back
			if plate.Face ~= face then
				plate.Face = face
			end
			local visible = true
			if front then
				local detail = covered[child]
				local native = child:FindFirstChildOfClass("SurfaceGui")
				local hasDetail = (
					detail
					and detail.Parent == playerGui
					and withinDrawRange(detail, cameraDistance)
				)
					or (
						native
						and native.Face == Enum.NormalId.Front
						and withinDrawRange(native, cameraDistance)
					)
				visible = not hasDetail
			end
			if plate.Enabled ~= visible then
				plate.Enabled = visible
			end
		end
	end
	return {
		update = function(boards: Instance?, info: Instance?, position: Vector3?, camera: Vector3?)
			viewPosition = camera or position
			for anchor, plate in mounted do
				local folder = anchor.Parent
				if
					not position
					or not folder
					or (folder ~= boards and folder ~= info)
					or plate.Parent ~= playerGui
				then
					remove(anchor)
				end
			end
			if position then
				updateFolder(boards, false, position, camera or position)
				updateFolder(info, true, position, camera or position)
			end
		end,
		coverFront = function(anchor: BasePart, detail: LayerCollector)
			covered[anchor] = detail
			local plate = mounted[anchor]
			local position = viewPosition
			if
				plate
				and plate.Face == Enum.NormalId.Front
				and position
				and withinDrawRange(detail, (position - anchor.Position).Magnitude)
			then
				plate.Enabled = false
			end
			detail.Destroying:Once(function()
				if covered[anchor] ~= detail then
					return
				end
				covered[anchor] = nil
				local current = mounted[anchor]
				if current then
					current.Enabled = true
				end
			end)
		end,
		clear = function()
			table.clear(covered)
			for anchor in mounted do
				remove(anchor)
			end
		end,
	}
end

return BoardPlates
