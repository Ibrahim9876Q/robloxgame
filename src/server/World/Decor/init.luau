--!strict

local Boards = require(script.Boards)
local Fallback = require(script.Fallback)
local Obstacles = require(script.Obstacles)
local Placement = require(script.Placement)
local PropPlacement = require(script.PropPlacement)
local TerrainSupport = require(script.TerrainSupport)
local Themes = require(script.Themes)
local Trees = require(script.Trees)
local Surfaces = require(script.Parent.Surfaces)

local Decor = {}
export type LayoutApi = Fallback.LayoutApi
type Slot = Fallback.Slot
type Island = Fallback.Island

local V = Vector3.new
local MAX_STATIC_PARTS = 8750 -- Reserve 250 parts for nearby client effects.
local defaultAccent = Color3.fromRGB(225, 209, 248)
local districtFeature: { [string]: string } = {
	pale_hollow = "mushroom_ring",
	rune_sanctum = "monument",
	aura_shrine = "mushroom_ring",
	starfall_isle = "monument",
	twilight_field = "ruin",
	lunar_crater = "monument",
	nebula_drift = "mushroom_ring",
	rift = "ruin",
	solar_array = "monument",
	constellation_peak = "ruin",
	hub_2 = "monument",
	hub_3 = "mushroom_ring",
}

function Decor.tree(frame: CFrame, theme: string, scale: number?): Model
	return Trees.make(frame, theme, scale)
end

function Decor.frameBoard(board: Model | BasePart, accent: Color3): Model?
	return Boards.frame(board, accent)
end

local function findLayout(world: Instance): LayoutApi
	local module = script.Parent:FindFirstChild("Layout")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if
			ok
			and type(result) == "table"
			and type(result.islands) == "function"
			and type(result.heightAt) == "function"
			and type(result.decorSlots) == "function"
			and type(result.boardSlots) == "function"
		then
			return result :: LayoutApi
		end
		warn("[Decor] Layout module unavailable; using zone markers")
	end
	return Fallback.layout(world)
end

local function frameBoards(world: Instance, islands: { Island }, heightAt: Placement.Height)
	local districts: { [string]: Island } = {}
	local ground = Surfaces.boardGround(world, heightAt)
	for _, island in islands do
		districts[island.id] = island
	end
	local function decorate(board: Model | BasePart, face: BasePart)
		local zone = board:GetAttribute("ZoneId")
		local found = districts[if typeof(zone) == "string" then zone else board.Name]
		if not found then
			local nearest = math.huge
			for _, island in islands do
				local offset = island.center - face.Position
				local gap = offset:Dot(offset)
				if gap < nearest then
					nearest, found = gap, island
				end
			end
		end
		local theme = if found then Themes.get(found.theme, found.id) else Themes.get("pale_hollow")
		Boards.frame(
			board,
			Boards.accent(face, if found then found.accent else defaultAccent),
			theme,
			ground
		)
	end
	for _, name in { "Boards", "InfoBoards", "Gates" } do
		local folder = world:FindFirstChild(name)
		if not folder then
			continue
		end
		for _, board in folder:GetChildren() do
			local face = if board:IsA("Model")
				then board:FindFirstChild("Face") or board:FindFirstChild("Sign") or board.PrimaryPart
				else board
			if face and face:IsA("BasePart") and (board:IsA("Model") or board:IsA("BasePart")) then
				decorate(board, face)
			end
		end
	end
	local geometry = world:FindFirstChild("Geometry")
	if geometry then
		for _, item in geometry:GetDescendants() do
			if item:IsA("BasePart") and item:FindFirstChild("Lettering") then
				decorate(item, item)
			end
		end
	end
end

local function gateNearEntrance(
	world: Instance,
	parent: Instance,
	island: Island,
	theme: Themes.Theme,
	heightAt: Placement.Height,
	index: Placement.Index,
	capacity: number
): number
	local spawns = world:FindFirstChild("Spawns")
	local spawn = spawns and spawns:FindFirstChild(island.id)
	if not spawn or not spawn:IsA("BasePart") then
		return 0
	end
	local entry = spawn.CFrame
	for _, offset in { 22, 33, 43, 52 } do
		for _, depth in { 10, -12, 25, -26, 36, -35 } do
			for _, side in { -1, 1 } do
				local slot: Slot = {
					cframe = entry * CFrame.new(side * offset, 0, depth),
					size = V(22, 13, 5),
					kind = "prop",
				}
				local count =
					PropPlacement.place(parent, slot, "gate", theme, heightAt, index, capacity)
				if count == 0 and offset >= 33 then
					slot.cframe *= CFrame.Angles(0, math.pi / 2, 0)
					count =
						PropPlacement.place(parent, slot, "gate", theme, heightAt, index, capacity)
				end
				if count > 0 then
					return count
				end
			end
		end
	end
	return 0
end

local function districtLandmark(
	parent: Instance,
	island: Island,
	theme: Themes.Theme,
	heightAt: Placement.Height,
	index: Placement.Index,
	capacity: number
): number
	for _, reach in { 28, 47, 66 } do
		for step = 0, 7 do
			local angle = (step + 0.31) * math.pi / 4
			local offset = V(math.cos(angle), 0, math.sin(angle)) * reach
			local slot: Slot = {
				cframe = CFrame.lookAt(island.center + offset, island.center),
				size = V(24, 31, 24),
				kind = "cluster",
			}
			local count =
				PropPlacement.place(parent, slot, "hero_statue", theme, heightAt, index, capacity)
			if count > 0 then
				return count
			end
		end
	end
	return 0
end

function Decor.build(worldFolder: Instance, layout: LayoutApi?)
	if worldFolder:FindFirstChild("Decor") then
		return
	end
	local source = layout or findLayout(worldFolder)
	local heightAt, supportMode = TerrainSupport.resolve(
		worldFolder,
		source.heightAt,
		(source :: LayoutApi & { decorHeightAt: Placement.Height? }).decorHeightAt
	)
	local islands = source.islands()
	frameBoards(worldFolder, islands, heightAt)
	local index, parts = Obstacles.collect(worldFolder)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	local requested, placed, gates, landmarks, retired = 0, 0, 0, 0, 0
	for _, island in islands do
		local theme = Themes.get(island.theme, island.id)
		local folder = Instance.new("Folder")
		folder.Name = island.id
		folder.Parent = decor
		local propIndex, gatePlaced, heroPlaced, featurePlaced = 0, false, false, false
		local slots = source.decorSlots(island.id)
		for _, slot in slots do
			if slot.kind == "prop" and slot.style == "gate" then
				local count = PropPlacement.place(
					folder,
					slot,
					"gate",
					theme,
					heightAt,
					index,
					MAX_STATIC_PARTS - parts
				)
				if count > 0 then
					parts += count
					placed += 1
					gatePlaced = true
				end
			end
		end
		local ordered: { Slot } = {}
		for _, slot in slots do
			if slot.style == "hero" or slot.style == "grove" or slot.style == "hero_statue" then
				table.insert(ordered, slot)
			end
		end
		for _, slot in slots do
			local style = slot.style
			if style == "groundcover" then
				retired += 1
			elseif
				style ~= "gate"
				and style ~= "grove"
				and style ~= "hero"
				and style ~= "hero_statue"
			then
				table.insert(ordered, slot)
			end
		end
		requested += #slots
		for _, slot in ordered do
			local style: string = slot.style or slot.kind
			local signature = districtFeature[island.id] or "crag"
			if slot.kind == "tree" then
				local roomy = math.min(slot.size.X, slot.size.Z) >= 18 and slot.size.Y >= 22
				style = if not heroPlaced and (style == "hero" or roomy) then "hero" else "tree"
			elseif not PropPlacement.supports(style) then
				style = slot.kind
			end
			if style == "cluster" then
				if featurePlaced and math.min(slot.size.X, slot.size.Z) < 12 then
					retired += 1
					continue
				end
				style = signature
			end
			if style == "prop" then
				propIndex += 1
				style = theme.props[(propIndex - 1) % #theme.props + 1]
			end
			local count, hero = PropPlacement.place(
				folder,
				slot,
				style,
				theme,
				heightAt,
				index,
				MAX_STATIC_PARTS - parts,
				not heroPlaced
			)
			featurePlaced = featurePlaced or (count > 0 and style == signature)
			if count == 0 then
				local retry = if style == "grove" and not heroPlaced
					then "hero"
					elseif slot.kind == "tree" and style == "hero" then "tree"
					elseif style == "waterfall" then "pool"
					else nil
				if retry then
					count, hero = PropPlacement.place(
						folder,
						slot,
						retry,
						theme,
						heightAt,
						index,
						MAX_STATIC_PARTS - parts
					)
				end
			end
			if count > 0 then
				parts += count
				placed += 1
				heroPlaced = heroPlaced or hero
			end
		end
		if not heroPlaced and #slots > 0 then
			local count =
				districtLandmark(folder, island, theme, heightAt, index, MAX_STATIC_PARTS - parts)
			parts += count
			heroPlaced = count > 0
		end
		if not gatePlaced then
			local count = gateNearEntrance(
				worldFolder,
				folder,
				island,
				theme,
				heightAt,
				index,
				MAX_STATIC_PARTS - parts
			)
			parts += count
			gatePlaced = count > 0
		end
		gates += if gatePlaced then 1 else 0
		landmarks += if heroPlaced then 1 else 0
	end
	decor:SetAttribute("Slots", requested)
	decor:SetAttribute("PlacedSlots", placed)
	decor:SetAttribute("RetiredScatterSlots", retired)
	decor:SetAttribute("DistrictLandmarks", landmarks)
	decor:SetAttribute("GroundSupport", supportMode)
	decor:SetAttribute("DistrictGates", gates)
	decor:SetAttribute("WorldParts", parts)
	decor.Parent = worldFolder
end

return Decor
