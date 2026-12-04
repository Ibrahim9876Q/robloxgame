--!strict
local BoardViews = require(script.Parent.BoardViews)
local Budget = require(script.Parent.WorldGuiBudget)
local Gui = require(script.Parent.Components.Gui)
local InfoText = require(script.Parent.InfoText)
local Theme = require(script.Parent.Theme)

local BoardPlates = {}
local range = Budget.BOARD_RANGE
local defaultTitleColor = Color3.fromRGB(222, 224, 245)
local achievementColor = Color3.fromRGB(244, 66, 170)

type Plates = { front: SurfaceGui, back: SurfaceGui }

local function metadata(anchor: BasePart, isInfo: boolean): (string, Color3)
	local accent = anchor:GetAttribute("BoardAccent")
	local fallback = if typeof(accent) == "Color3" then accent else defaultTitleColor
	local site = anchor:GetAttribute("MapBoard")
	local zoneId = if typeof(site) == "string" then site:match("^Gate/(.+)$") else nil
	if zoneId then
		local zone = Theme.zones[zoneId]
		local title = if zone then zone.name else zoneId:gsub("_", " ")
		return string.upper(title), fallback
	end
	if isInfo then
		local info = InfoText[anchor.Name]
		if info then
			return string.upper(info.title), info.accent
		end
		local floor = anchor.Name:match("^floor(%d+)$")
		if floor then
			return "FLOOR " .. floor .. " DIRECTORY", fallback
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
	local title = anchor.Name:gsub("(%l)(%u)", "%1 %2"):gsub("_", " ")
	return string.upper(title), fallback
end

local function mount(anchor: BasePart, isInfo: boolean): Plates
	local title, accent = metadata(anchor, isInfo)
	local front = Instance.new("SurfaceGui")
	front.Name = "FarPlateFront"
	front.Face = Enum.NormalId.Front
	front.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	front.PixelsPerStud = 12
	front.MaxDistance = range
	front.LightInfluence = 0
	front.Brightness = 1.15
	front.Active = false
	-- Above the static directory until its full view is in range.
	front.ZOffset = 1

	local panel =
		Gui.frame(front, "Plate", UDim2.fromScale(0.98, 0.97), UDim2.fromScale(0.01, 0.015))
	local _, border = Gui.panelFace(panel, accent, Color3.fromRGB(12, 10, 14), true)
	border.Color = accent:Lerp(Theme.ink, 0.27)
	local label =
		Gui.text(panel, title, UDim2.fromScale(0.89, 0.66), UDim2.fromScale(0.055, 0.17), 150, true)
	label.Name = "Title"
	label.TextWrapped = false
	label.TextScaled = true
	label.TextColor3 = Theme.readable(accent)

	local back = front:Clone()
	back.Name = "FarPlateBack"
	back.Face = Enum.NormalId.Back
	front.Parent = anchor
	back.Parent = anchor
	return { front = front, back = back }
end

local function showsFront(surface: SurfaceGui?, distance: number, parent: Instance): boolean
	return surface ~= nil
		and surface.Parent == parent
		and surface.Face == Enum.NormalId.Front
		and surface.Enabled
		and (surface.MaxDistance == 0 or distance <= surface.MaxDistance)
end

function BoardPlates.new(playerGui: PlayerGui)
	local mounted: { [BasePart]: Plates } = {}
	local covered: { [BasePart]: SurfaceGui } = {}
	local function remove(anchor: BasePart)
		local pair = mounted[anchor]
		if pair then
			mounted[anchor] = nil
			pair.front:Destroy()
			pair.back:Destroy()
		end
	end
	local function updateFace(anchor: BasePart, isInfo: boolean, eye: Vector3)
		local distance = (eye - anchor.Position).Magnitude
		if distance > range then
			return
		end
		local pair = mounted[anchor]
		if not pair then
			pair = mount(anchor, isInfo)
			mounted[anchor] = pair
		end
		local directory = anchor:FindFirstChild("Directory")
		local nativeNear = distance <= Budget.BOARD_DETAIL_RANGE
			and directory ~= nil
			and directory:IsA("SurfaceGui")
			and showsFront(directory, distance, anchor)
		pair.front.Enabled = not nativeNear and not showsFront(covered[anchor], distance, playerGui)
	end
	local function updateFolder(folder: Instance?, isInfo: boolean, eye: Vector3)
		if folder then
			for _, child in folder:GetChildren() do
				if child:IsA("BasePart") then
					updateFace(child, isInfo, eye)
				end
			end
		end
	end
	local function updateGates(gates: Instance?, eye: Vector3)
		if gates then
			for _, gate in gates:GetChildren() do
				local sign = gate:FindFirstChild("Sign")
				if sign and sign:IsA("BasePart") then
					updateFace(sign, false, eye)
				end
			end
		end
	end
	return {
		update = function(boards: Instance?, info: Instance?, gates: Instance?, eye: Vector3?)
			for anchor in mounted do
				local folder = anchor.Parent
				local isGate = gates ~= nil and folder ~= nil and folder.Parent == gates
				-- Keep recently drawn plates resident just outside the renderer's cutoff.
				if
					not eye
					or not folder
					or (folder ~= boards and folder ~= info and not isGate)
					or (eye - anchor.Position).Magnitude > range + 24
				then
					remove(anchor)
				end
			end
			if eye then
				updateFolder(boards, false, eye)
				updateFolder(info, true, eye)
				updateGates(gates, eye)
			end
		end,
		coverFront = function(anchor: BasePart, detail: SurfaceGui)
			covered[anchor] = detail
			detail.Destroying:Once(function()
				if covered[anchor] == detail then
					covered[anchor] = nil
					local pair = mounted[anchor]
					if pair then
						pair.front.Enabled = true
					end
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
